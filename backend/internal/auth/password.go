package auth

import (
	"crypto/rand"
	"crypto/subtle"
	"unicode/utf8"

	"golang.org/x/crypto/argon2"
)

const saltSize = 16
const keySize = 32
const passwordVersion = 1

func validPassword(password string) bool {
	return len(password) <= 128 && utf8.RuneCountInString(password) >= 12
}

func derive(password string, salt []byte) []byte {
	return argon2.IDKey([]byte(password), salt, 2, 64*1024, 1, keySize)
}

func hashPassword(password string) []byte {
	record := make([]byte, 1+saltSize, 1+saltSize+keySize)
	record[0] = passwordVersion
	rand.Read(record[1:])
	return append(record, derive(password, record[1:])...)
}

func verifyPassword(password string, record []byte) bool {
	if len(record) != 1+saltSize+keySize || record[0] != passwordVersion {
		return false
	}
	key := derive(password, record[1:1+saltSize])
	return subtle.ConstantTimeCompare(key, record[1+saltSize:]) == 1
}
