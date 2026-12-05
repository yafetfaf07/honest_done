package entities

const (
	ProviderGoogle   = "google"
	ProviderTelegram = "telegram"
)

type UserIdentity struct {
	ID             string
	UserID         string
	Provider       string
	ProviderUserID string
	AvatarURL      string
}
