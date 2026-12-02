package config

import (
	"os"
	"path/filepath"
	"testing"
)

func TestLoadFindsEnvFileInParentDir(t *testing.T) {
	root := t.TempDir()
	envFile := filepath.Join(root, ".env")
	content := "DATABASE_URL=postgres://postgres:postgres@localhost:5432/personal_prod?sslmode=disable\nPORT=8080\nREDIS_ADDR=localhost:6380\nJWT_SECRET=change-me\nOPENROUTER_ENCRYPTION_KEY=MDEyMzQ1Njc4OTAxMjM0NTY3ODkwMTIzNDU2Nzg5MDE=\n"
	if err := os.WriteFile(envFile, []byte(content), 0o600); err != nil {
		t.Fatalf("failed to write env file: %v", err)
	}

	nestedDir := filepath.Join(root, "cmd", "api")
	if err := os.MkdirAll(nestedDir, 0o755); err != nil {
		t.Fatalf("failed to create nested dir: %v", err)
	}

	oldWd, err := os.Getwd()
	if err != nil {
		t.Fatalf("failed to get working directory: %v", err)
	}
	defer func() { _ = os.Chdir(oldWd) }()

	if err := os.Chdir(nestedDir); err != nil {
		t.Fatalf("failed to change working directory: %v", err)
	}

	for _, key := range []string{"DATABASE_URL", "PORT", "REDIS_ADDR", "JWT_SECRET", "OPENROUTER_ENCRYPTION_KEY"} {
		_ = os.Unsetenv(key)
	}

	cfg, err := Load()
	if err != nil {
		t.Fatalf("Load() returned error: %v", err)
	}
	if cfg.DatabaseURL != "postgres://postgres:postgres@localhost:5432/personal_prod?sslmode=disable" {
		t.Fatalf("unexpected database URL: %q", cfg.DatabaseURL)
	}
	if cfg.Port != "8080" {
		t.Fatalf("unexpected port: %q", cfg.Port)
	}
	if cfg.OpenRouterEncryptionKey != "MDEyMzQ1Njc4OTAxMjM0NTY3ODkwMTIzNDU2Nzg5MDE=" {
		t.Fatal("OpenRouter encryption key was not loaded")
	}
}
