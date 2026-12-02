package security

import (
	"crypto/aes"
	"crypto/cipher"
	"crypto/rand"
	"encoding/base64"
	"errors"
	"fmt"
	"io"
	"strings"
)

var ErrEncryptionKeyUnavailable = errors.New("OpenRouter encryption is not configured")

// SecretEncryptor uses AES-256-GCM. The environment value is a Base64-encoded
// random 32-byte master key; callers should not log either input or output.
type SecretEncryptor struct {
	aead cipher.AEAD
}

func NewSecretEncryptor(base64MasterKey string) (*SecretEncryptor, error) {
	if strings.TrimSpace(base64MasterKey) == "" {
		return nil, ErrEncryptionKeyUnavailable
	}
	key, err := base64.StdEncoding.DecodeString(strings.TrimSpace(base64MasterKey))
	if err != nil {
		return nil, fmt.Errorf("decode OpenRouter encryption key: %w", err)
	}
	if len(key) != 32 {
		return nil, errors.New("OpenRouter encryption key must decode to exactly 32 bytes")
	}
	block, err := aes.NewCipher(key)
	if err != nil {
		return nil, fmt.Errorf("initialize AES cipher: %w", err)
	}
	aead, err := cipher.NewGCM(block)
	if err != nil {
		return nil, fmt.Errorf("initialize AES-GCM: %w", err)
	}
	return &SecretEncryptor{aead: aead}, nil
}

// Encrypt binds ciphertext to a user ID with GCM additional authenticated
// data, preventing a valid envelope from being moved between user records.
func (e *SecretEncryptor) Encrypt(userID string, plaintext []byte) (string, error) {
	if e == nil || e.aead == nil {
		return "", ErrEncryptionKeyUnavailable
	}
	nonce := make([]byte, e.aead.NonceSize())
	if _, err := io.ReadFull(rand.Reader, nonce); err != nil {
		return "", fmt.Errorf("generate encryption nonce: %w", err)
	}
	sealed := e.aead.Seal(nil, nonce, plaintext, []byte(userID))
	payload := append(nonce, sealed...)
	return "v1:" + base64.RawStdEncoding.EncodeToString(payload), nil
}

func (e *SecretEncryptor) Decrypt(userID string, envelope string) ([]byte, error) {
	if e == nil || e.aead == nil {
		return nil, ErrEncryptionKeyUnavailable
	}
	version, encoded, ok := strings.Cut(envelope, ":")
	if !ok || version != "v1" {
		return nil, errors.New("unsupported encrypted secret format")
	}
	payload, err := base64.RawStdEncoding.DecodeString(encoded)
	if err != nil {
		return nil, errors.New("invalid encrypted secret format")
	}
	nonceSize := e.aead.NonceSize()
	if len(payload) < nonceSize+e.aead.Overhead() {
		return nil, errors.New("invalid encrypted secret length")
	}
	nonce, ciphertext := payload[:nonceSize], payload[nonceSize:]
	plaintext, err := e.aead.Open(nil, nonce, ciphertext, []byte(userID))
	if err != nil {
		return nil, errors.New("could not decrypt stored secret")
	}
	return plaintext, nil
}
