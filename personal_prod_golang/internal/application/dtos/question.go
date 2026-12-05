package dtos

type CreateQuestionOption struct {
	Text      string `json:"text" binding:"required"`
	IsCorrect bool   `json:"is_correct"`
}

type CreateQuestionRequest struct {
	Name    string                 `json:"name"`
	Options []CreateQuestionOption `json:"options"`
}

type QuestionOptionResponse struct {
	ID   string `json:"id"`
	Text string `json:"text"`
	// Correctness is deliberately excluded from quiz payloads. The client
	// should not receive the answer key before submitting the user's choice.
	IsCorrect bool `json:"-"`
}

type GetQuestionResponse struct {
	ID     string `json:"id"`
	Text   string `json:"text"`
	TodoId string `json:"todo_id"`
	// Options were already stored in question_options but never returned, so
	// no quiz client could render a question.
	Options []QuestionOptionResponse `json:"options"`
}

// AnswerQuestionRequest is the payload for recording a user's answer.
type AnswerQuestionRequest struct {
	OptionId string `json:"option_id" binding:"required"`
}

// AnswerResponse reports quiz progress after an answer is recorded. When
// TaskCompleted is true the user answered all questions with >= 50% accuracy
// and the task was auto-marked complete.
type AnswerResponse struct {
	TaskId        string `json:"task_id"`
	QuestionId    string `json:"question_id"`
	AnsweredCount int64  `json:"answered_count"`
	CorrectCount  int64  `json:"correct_count"`
	TotalCount    int64  `json:"total_count"`
	ScorePct      int    `json:"score_pct"`
	Passed        bool   `json:"passed"`
	NeedsMoreWork bool   `json:"needs_more_work"`
	TaskCompleted bool   `json:"task_completed"`
}
