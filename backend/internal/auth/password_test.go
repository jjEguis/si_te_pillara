package auth

import "testing"

func BenchmarkArgon2id(b *testing.B) {
	for b.Loop() {
		hashPassword("contraseña ficticia de calibración")
	}
}
