package security

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"net/http"
	"net/url"
	"strings"
	"time"
)

var (
	ErrGoogleNotConfigured = errors.New("google sign-in is not configured on the server")
	ErrInvalidGoogleToken  = errors.New("invalid or expired google id token")
)

type GoogleClaims struct {
	Subject       string
	Email         string
	EmailVerified bool
	Name          string
	Picture       string
}

type GoogleTokenVerifier interface {
	VerifyIDToken(ctx context.Context, idToken string) (*GoogleClaims, error)
}

type HTTPGoogleTokenVerifier struct {
	clientID   string
	httpClient *http.Client
	endpoint   string
}

func NewGoogleTokenVerifier(clientID string) *HTTPGoogleTokenVerifier {
	return &HTTPGoogleTokenVerifier{
		clientID: strings.TrimSpace(clientID),
		httpClient: &http.Client{
			Timeout: 5 * time.Second,
		},
		endpoint: "https://oauth2.googleapis.com/tokeninfo",
	}
}

func (v *HTTPGoogleTokenVerifier) VerifyIDToken(ctx context.Context, idToken string) (*GoogleClaims, error) {
	if v.clientID == "" {
		return nil, ErrGoogleNotConfigured
	}
	token := strings.TrimSpace(idToken)
	if token == "" {
		return nil, ErrInvalidGoogleToken
	}

	reqURL := fmt.Sprintf("%s?id_token=%s", v.endpoint, url.QueryEscape(token))
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, reqURL, nil)
	if err != nil {
		return nil, err
	}

	resp, err := v.httpClient.Do(req)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusOK {
		return nil, ErrInvalidGoogleToken
	}

	var payload struct {
		Sub           string `json:"sub"`
		Aud           string `json:"aud"`
		Iss           string `json:"iss"`
		Email         string `json:"email"`
		EmailVerified string `json:"email_verified"`
		Name          string `json:"name"`
		Picture       string `json:"picture"`
	}
	if err := json.NewDecoder(resp.Body).Decode(&payload); err != nil {
		return nil, ErrInvalidGoogleToken
	}

	if payload.Sub == "" || payload.Aud != v.clientID {
		return nil, ErrInvalidGoogleToken
	}
	if payload.Iss != "https://accounts.google.com" && payload.Iss != "accounts.google.com" {
		return nil, ErrInvalidGoogleToken
	}
	if payload.EmailVerified != "true" {
		return nil, ErrInvalidGoogleToken
	}

	return &GoogleClaims{
		Subject:       payload.Sub,
		Email:         strings.ToLower(strings.TrimSpace(payload.Email)),
		EmailVerified: true,
		Name:          strings.TrimSpace(payload.Name),
		Picture:       payload.Picture,
	}, nil
}
