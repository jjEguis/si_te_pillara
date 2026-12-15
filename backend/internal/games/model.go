package games

import (
	"time"

	"github.com/google/uuid"
)

const (
	waiting       = "WAITING"
	active        = "ACTIVE"
	completed     = "COMPLETED"
	cancelled     = "CANCELLED"
	open          = "OPEN"
	revealed      = "REVEALED"
	answerPhase   = "ANSWER"
	predictPhase  = "PREDICT"
	reviewPhase   = "REVIEW"
	resultsPhase  = "RESULTS"
	newGameRounds = 10
)

type CreateInput struct {
	CategoryID        uuid.UUID `json:"categoryId"`
	CategorySelection string    `json:"categorySelection,omitempty"`
	QuestionCount     int       `json:"questionCount"`
	Mode              string    `json:"mode"`
	QuestionType      string    `json:"questionType"`
}

type Command struct {
	Action     string
	TurnID     uuid.UUID
	OptionID   *uuid.UUID `json:"optionId,omitempty"`
	AnswerText *string    `json:"answerText,omitempty"`
	Accepted   *bool      `json:"accepted,omitempty"`
}

type Player struct {
	UserID      uuid.UUID `json:"userId"`
	DisplayName string    `json:"displayName"`
	Score       int       `json:"score"`
	HasAvatar   bool      `json:"hasAvatar,omitempty"`
}

type Summary struct {
	GameID            uuid.UUID  `json:"gameId"`
	CategoryID        uuid.UUID  `json:"categoryId"`
	CategoryTitle     string     `json:"categoryTitle"`
	CreatedBy         uuid.UUID  `json:"createdBy"`
	Mode              string     `json:"mode"`
	QuestionType      string     `json:"questionType"`
	QuestionCount     int        `json:"questionCount"`
	Status            string     `json:"status"`
	Version           int64      `json:"version"`
	CreatedAt         time.Time  `json:"createdAt"`
	CompletedAt       *time.Time `json:"completedAt,omitempty"`
	Phase             string     `json:"phase,omitempty"`
	CategorySelection string     `json:"categorySelection,omitempty"`
	*PhaseProgress
}

type PhaseProgress struct {
	OwnProgress     int `json:"ownProgress"`
	PartnerProgress int `json:"partnerProgress"`
	PhaseTotal      int `json:"phaseTotal"`
}

type Option struct {
	ID    uuid.UUID `json:"id"`
	Label string    `json:"label"`
}

type Turn struct {
	ID              uuid.UUID `json:"id"`
	Ordinal         int       `json:"ordinal"`
	Status          string    `json:"status"`
	Type            string    `json:"type"`
	Prompt          string    `json:"prompt"`
	Role            string    `json:"role"`
	Options         []Option  `json:"options"`
	OwnAnswered     bool      `json:"ownAnswered"`
	PartnerAnswered bool      `json:"partnerAnswered"`
	OwnAcknowledged bool      `json:"ownAcknowledged"`
	Reveal          *Reveal   `json:"reveal,omitempty"`
}

type Reveal struct {
	Answer     string `json:"answer"`
	Prediction string `json:"prediction"`
	Accepted   *bool  `json:"accepted,omitempty"`
}

type Snapshot struct {
	Summary
	Players      []Player       `json:"players"`
	Turn         *Turn          `json:"turn,omitempty"`
	PlayedRounds int            `json:"playedRounds"`
	Details      []ResultDetail `json:"details,omitempty"`
	WinnerID     *uuid.UUID     `json:"winnerId,omitempty"`
	Tied         bool           `json:"tied,omitempty"`
}

type ResultDetail struct {
	Ordinal     int       `json:"ordinal"`
	Prompt      string    `json:"prompt"`
	SubjectID   uuid.UUID `json:"subjectId"`
	PredictorID uuid.UUID `json:"predictorId"`
	Reveal
}

type Event struct {
	Type     string    `json:"type"`
	GameID   uuid.UUID `json:"gameId"`
	Version  int64     `json:"version"`
	CoupleID uuid.UUID `json:"-"`
}

type Stats struct {
	Matches       int `json:"matches"`
	Competitive   int `json:"competitive"`
	OwnWins       int `json:"ownWins"`
	PartnerWins   int `json:"partnerWins"`
	Ties          int `json:"ties"`
	Correct       int `json:"correct"`
	Opportunities int `json:"opportunities"`
}

type problem struct {
	status        int
	code, message string
}

func (p *problem) Error() string { return p.code }

var (
	missing       = &problem{404, "GAME_NOT_FOUND", "No encontramos esa partida."}
	noCouple      = &problem{409, "NO_ACTIVE_COUPLE", "Vincula a tu pareja antes de jugar en línea."}
	closed        = &problem{409, "TURN_CLOSED", "El turno o la partida ya cambiaron. Actualiza para continuar."}
	invalidAnswer = &problem{400, "INVALID_ANSWER", "Envía una respuesta válida para esta pregunta."}
	keyConflict   = &problem{409, "IDEMPOTENCY_CONFLICT", "La clave de reintento corresponde a otra operación."}
	notFinished   = &problem{409, "GAME_NOT_FINISHED", "La revancha solo está disponible cuando la partida terminó."}
)
