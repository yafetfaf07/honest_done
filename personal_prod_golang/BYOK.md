# OpenRouter BYOK configuration

The API stores each user's OpenRouter key only as a versioned AES-256-GCM ciphertext in PostgreSQL. The master encryption key is server-only and must never be sent to Flutter, committed, or logged.

## Configure the server

1. Generate a random 32-byte value and Base64-encode it (for example, `openssl rand -base64 32`).
2. Put the result in the backend's ignored `.env` file as `OPENROUTER_ENCRYPTION_KEY=<generated-value>`, or inject it through the deployment secret manager.
3. Keep a protected backup. Existing encrypted keys cannot be decrypted if this master key is lost. Rotating it requires a migration that decrypts/re-encrypts all stored user keys; do not simply replace it.
4. Use HTTPS between the mobile app and backend in production. The Flutter app sends the provider key only to the backend over the authenticated key-save endpoint and never stores it in local preferences.

`.env.example` contains only an empty placeholder. It is intentionally not a usable encryption key. If the variable is missing, the rest of the API starts normally but BYOK endpoints return `503`.

## Authenticated endpoints

- `GET /api/v1/user/openrouter-key` — returns `{ "configured": boolean }`; never returns the secret.
- `POST /api/v1/user/openrouter-key` — accepts `{ "api_key": "sk-or-..." }`, encrypts, and stores the ciphertext.
- `DELETE /api/v1/user/openrouter-key` — removes the saved ciphertext.
- `POST /api/v1/ai/chat` — proxies `{ "model": "...", "messages": [{"role":"user","content":"..."}], "max_tokens": 1024 }` through OpenRouter using the authenticated user's decrypted key. The key is not included in the response.
