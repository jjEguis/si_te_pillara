package couples

import (
	"crypto/hmac"
	"crypto/rand"
	"crypto/sha256"
	"strings"

	"github.com/jjEguis/si_te_pillara/backend/internal/platform/tokens"
)

const (
	invitationAlphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	invitationLength   = 6
	legacyCodeBytes    = 16
	minInviteKeyLength = 32
)

func newInvitationCode() string {
	var code [invitationLength]byte
	rand.Read(code[:])
	for i, b := range code {
		// The alphabet has 32 characters, so masking five bits is unbiased.
		code[i] = invitationAlphabet[b&31]
	}
	return string(code[:])
}

func invitationHash(code string, key []byte) []byte {
	code = strings.TrimSpace(code)
	if len(code) != invitationLength {
		return tokens.Hash(code, legacyCodeBytes)
	}
	if len(key) < minInviteKeyLength {
		return nil
	}
	code = strings.ToUpper(code)
	if len(code) != invitationLength || strings.IndexFunc(code, func(r rune) bool {
		return !strings.ContainsRune(invitationAlphabet, r)
	}) >= 0 {
		return nil
	}
	mac := hmac.New(sha256.New, key)
	mac.Write([]byte(code))
	return mac.Sum(nil)
}
