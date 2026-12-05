package entities

import "strings"

const (
	// CoachSunny is the friendly, low-pressure coach (easy questions).
	CoachSunny = "sunny"
	// CoachSpark is the balanced coach who gives steady pressure (medium questions).
	CoachSpark = "spark"
	// CoachGrind is the strict coach who won't let you slip (hard questions).
	CoachGrind = "grind"
)

func IsValidCoach(raw string) bool {
	switch strings.ToLower(strings.TrimSpace(raw)) {
	case CoachSunny, CoachSpark, CoachGrind:
		return true
	default:
		return false
	}
}

func NormalizeCoach(raw string) string {
	cleaned := strings.ToLower(strings.TrimSpace(raw))
	if IsValidCoach(cleaned) {
		return cleaned
	}
	return CoachSpark
}
