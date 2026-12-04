package realtime

import (
	"context"
	"database/sql"
	"errors"
	"net/http"
	"strings"
	"sync"
	"time"

	"github.com/google/uuid"
	"github.com/gorilla/websocket"
	"github.com/jjEguis/si_te_pillara/backend/internal/games"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/httpapi"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/metrics"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/tokens"
)

const protocol = "pillara.v1"

type ticket struct {
	user    httpapi.Identity
	expires time.Time
}
type client struct {
	user   httpapi.Identity
	events chan games.Event
	done   chan struct{}
	once   sync.Once
}

func (c *client) close() { c.once.Do(func() { close(c.done) }) }

type Hub struct {
	Metrics       *metrics.Recorder
	DB            *sql.DB
	Authenticate  func(context.Context, string) (httpapi.Identity, error)
	Valid         func(context.Context, httpapi.Identity) bool
	AllowedOrigin func(string) bool
	mu            sync.Mutex
	tickets       map[string]ticket
	clients       map[*client]struct{}
}

func New(db *sql.DB, authenticate func(context.Context, string) (httpapi.Identity, error), valid func(context.Context, httpapi.Identity) bool, origin func(string) bool) *Hub {
	return &Hub{DB: db, Authenticate: authenticate, Valid: valid, AllowedOrigin: origin, tickets: make(map[string]ticket), clients: make(map[*client]struct{})}
}

func (h *Hub) Ticket(w http.ResponseWriter, r *http.Request) {
	now := time.Now()
	code, _ := tokens.New(24)
	h.mu.Lock()
	for key, value := range h.tickets {
		if !now.Before(value.expires) {
			delete(h.tickets, key)
		}
	}
	if len(h.tickets) >= 1024 {
		h.mu.Unlock()
		w.Header().Set("Retry-After", "30")
		httpapi.Error(w, r, 429, "RATE_LIMITED", "Intenta conectar de nuevo en unos momentos.")
		return
	}
	h.tickets[code] = ticket{user: httpapi.User(r), expires: now.Add(30 * time.Second)}
	h.mu.Unlock()
	httpapi.JSON(w, 201, map[string]string{"ticket": code})
}

func (h *Hub) identity(r *http.Request) (httpapi.Identity, error) {
	if r.Header.Get("Authorization") != "" {
		return h.Authenticate(r.Context(), r.Header.Get("Authorization"))
	}
	for _, subprotocol := range websocket.Subprotocols(r) {
		code, ok := strings.CutPrefix(subprotocol, "ticket.")
		if !ok {
			continue
		}
		h.mu.Lock()
		t, exists := h.tickets[code]
		delete(h.tickets, code)
		h.mu.Unlock()
		if exists && time.Now().Before(t.expires) && h.Valid(r.Context(), t.user) {
			return t.user, nil
		}
	}
	return httpapi.Identity{}, sql.ErrNoRows
}

func (h *Hub) Connect(w http.ResponseWriter, r *http.Request) {
	if origin := r.Header.Get("Origin"); origin != "" && !h.AllowedOrigin(origin) {
		httpapi.Error(w, r, 403, "ORIGIN_NOT_ALLOWED", "El origen no tiene acceso.")
		return
	}
	if !websocket.IsWebSocketUpgrade(r) {
		httpapi.Error(w, r, 400, "UPGRADE_REQUIRED", "Conecta mediante WebSocket.")
		return
	}
	user, err := h.identity(r)
	if errors.Is(err, sql.ErrNoRows) {
		httpapi.Unauthorized(w, r)
		return
	}
	if err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	// A complete block-mode game can publish up to 60 answers and reviews in a burst.
	c := &client{user: user, events: make(chan games.Event, 64), done: make(chan struct{})}
	h.mu.Lock()
	if len(h.clients) >= 512 {
		h.mu.Unlock()
		w.Header().Set("Retry-After", "30")
		httpapi.Error(w, r, 429, "RATE_LIMITED", "Intenta conectar de nuevo en unos momentos.")
		return
	}
	h.clients[c] = struct{}{}
	h.mu.Unlock()
	defer func() {
		h.mu.Lock()
		delete(h.clients, c)
		h.mu.Unlock()
		c.close()
	}()
	upgrader := websocket.Upgrader{Subprotocols: []string{protocol}, CheckOrigin: func(r *http.Request) bool {
		o := r.Header.Get("Origin")
		return o == "" || h.AllowedOrigin(o)
	}, Error: func(w http.ResponseWriter, r *http.Request, status int, _ error) {
		httpapi.Error(w, r, status, "UPGRADE_FAILED", "No pudimos abrir el canal de avisos.")
	}}
	socket, err := upgrader.Upgrade(w, r, nil)
	if err != nil {
		return
	}
	defer socket.Close()
	if h.Metrics != nil {
		h.Metrics.Open.Add(1)
		defer h.Metrics.Open.Add(-1)
	}
	socket.SetReadLimit(512)
	_ = socket.SetReadDeadline(time.Now().Add(35 * time.Second))
	socket.SetPongHandler(func(string) error { return socket.SetReadDeadline(time.Now().Add(35 * time.Second)) })
	go func() {
		defer c.close()
		for {
			if _, _, err := socket.ReadMessage(); err != nil {
				return
			}
		}
	}()
	h.write(context.WithoutCancel(r.Context()), socket, c)
}

func (h *Hub) write(parent context.Context, socket *websocket.Conn, c *client) {
	ping := time.NewTicker(15 * time.Second)
	defer ping.Stop()
	for {
		select {
		case <-c.done:
			return
		case <-ping.C:
			ctx, cancel := context.WithTimeout(parent, 2*time.Second)
			authenticated := h.Valid(ctx, c.user)
			cancel()
			if !authenticated {
				return
			}
			if err := socket.WriteControl(websocket.PingMessage, nil, time.Now().Add(3*time.Second)); err != nil {
				return
			}
		case event := <-c.events:
			if !h.writeEvents(parent, socket, c, event) {
				return
			}
		}
	}
}

func (h *Hub) writeEvents(parent context.Context, socket *websocket.Conn, c *client, first games.Event) bool {
	// Fast confirmations can queue before the database check completes. Check the
	// session and single active membership once for each batch already queued.
	var batch [16]games.Event
	batch[0] = first
	n := 1
collect:
	for n < len(batch) {
		select {
		case batch[n] = <-c.events:
			n++
		default:
			break collect
		}
	}
	ctx, cancel := context.WithTimeout(parent, 2*time.Second)
	defer cancel()
	if !h.Valid(ctx, c.user) {
		return false
	}
	var couple uuid.UUID
	if err := h.DB.QueryRowContext(ctx, `SELECT m.couple_id FROM couple_members m JOIN couples c ON c.id=m.couple_id
WHERE m.user_id=$1 AND m.active AND c.status='active'`, c.user.UserID).Scan(&couple); err != nil {
		couple = uuid.Nil
	}
	for _, event := range batch[:n] {
		select {
		case <-c.done:
			return false
		default:
		}
		if event.CoupleID != uuid.Nil && event.CoupleID != couple {
			continue
		}
		var payload any = event
		if event.Type == "couple.changed" {
			payload = map[string]string{"type": event.Type}
		}
		_ = socket.SetWriteDeadline(time.Now().Add(3 * time.Second))
		if err := socket.WriteJSON(payload); err != nil {
			return false
		}
		if h.Metrics != nil {
			h.Metrics.Sent.Add(1)
		}
	}
	return true
}

func (h *Hub) Publish(event games.Event, users []uuid.UUID) {
	h.mu.Lock()
	defer h.mu.Unlock()
	for c := range h.clients {
		for _, u := range users {
			if u != c.user.UserID {
				continue
			}
			select {
			case c.events <- event:
			default:
				if h.Metrics != nil {
					h.Metrics.Overloads.Add(1)
				}
				c.close()
			}
			break
		}
	}
}

func (h *Hub) Revoke(id uuid.UUID) {
	h.mu.Lock()
	defer h.mu.Unlock()
	for c := range h.clients {
		if c.user.SessionID == id {
			c.close()
		}
	}
	for code, t := range h.tickets {
		if t.user.SessionID == id {
			delete(h.tickets, code)
		}
	}
}
