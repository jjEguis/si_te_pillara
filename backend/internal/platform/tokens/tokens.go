package tokens

import (
	"crypto/rand"
	"crypto/sha256"
	"encoding/base64"
)

var encoding = base64.RawURLEncoding.Strict()

func New(size int) (string, []byte) {
	random := make([]byte, size)
	rand.Read(random)
	code := encoding.EncodeToString(random)
	return code, Hash(code, size)
}

func Hash(code string, size int) []byte {
	if len(code) != encoding.EncodedLen(size) {
		return nil
	}
	if decoded, err := encoding.DecodeString(code); err != nil || len(decoded) != size {
		return nil
	}
	digest := sha256.Sum256([]byte(code))
	return digest[:]
}
