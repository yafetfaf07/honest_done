package security

import (
	"encoding/base64"
	"strings"
	"testing"
)

func TestSecretEncryptorRoundTripAndUserBinding(t *testing.T) {
	master := base64.StdEncoding.EncodeToString([]byte("01234567890123456789012345678901"))
	encryptor, err := NewSecretEncryptor(master)
	if err != nil {
		t.Fatalf("NewSecretEncryptor() error = %v", err)
	}

	secret := []byte("sk-or-v1-test-only-secret")
	envelope, err := encryptor.Encrypt("user-1", secret)
	if err != nil {
		t.Fatalf("Encrypt() error = %v", err)
	}
	if strings.Contains(envelope, string(secret)) {
		t.Fatal("encrypted envelope contains plaintext")
	}

	plain, err := encryptor.Decrypt("user-1", envelope)
	if err != nil {
		t.Fatalf("Decrypt() error = %v", err)
	}
	if string(plain) != string(secret) {
		t.Fatal("decrypted value differs from original")
	}

	if _, err := encryptor.Decrypt("user-2", envelope); err == nil {
		t.Fatal("Decrypt() with a different user ID should fail")
	}
}

func TestNewSecretEncryptorRejectsMissingOrWrongSizedKey(t *testing.T) {
	if _, err := NewSecretEncryptor(""); err != ErrEncryptionKeyUnavailable {
		t.Fatalf("missing key error = %v, want %v", err, ErrEncryptionKeyUnavailable)
	}
	tooShort := base64.StdEncoding.EncodeToString([]byte("short"))
	if _, err := NewSecretEncryptor(tooShort); err == nil {
		t.Fatal("expected wrong-sized master key to be rejected")
	}
}
