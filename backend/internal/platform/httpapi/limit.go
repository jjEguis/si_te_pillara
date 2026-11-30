package httpapi

import (
	"math"
	"net"
	"net/http"
	"net/netip"
	"strconv"
	"sync"
	"time"
)

func LimitIP(limit int, period time.Duration) func(http.Handler) http.Handler {
	var mu sync.Mutex
	var until time.Time
	hits := make(map[string]int)
	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			addr, _, err := net.SplitHostPort(r.RemoteAddr)
			if err != nil {
				addr = r.RemoteAddr
			}
			if ip, err := netip.ParseAddr(addr); err == nil {
				ip = ip.Unmap()
				addr = ip.String()
				if ip.Is6() {
					prefix, _ := ip.Prefix(64)
					addr = prefix.String()
				}
			}
			now := time.Now()
			mu.Lock()
			if !now.Before(until) {
				clear(hits)
				until = now.Add(period)
			}
			count, known := hits[addr]
			allowed := count < limit && (known || len(hits) < 4096)
			if allowed {
				hits[addr]++
			}
			retry := int(math.Ceil(until.Sub(now).Seconds()))
			mu.Unlock()
			if !allowed {
				w.Header().Set("Retry-After", strconv.Itoa(retry))
				Error(w, r, http.StatusTooManyRequests, "RATE_LIMITED", "Inténtalo de nuevo en unos momentos.")
				return
			}
			next.ServeHTTP(w, r)
		})
	}
}
