package insights

import (
	"context"
	"errors"
	"fmt"
	"math"
	"time"

	"github.com/google/uuid"
	"github.com/yafetfaf07/personal_prod.git/internal/application/dtos"
	goalusecase "github.com/yafetfaf07/personal_prod.git/internal/application/usecases/goal"
	"github.com/yafetfaf07/personal_prod.git/internal/domain/entities"
	"github.com/yafetfaf07/personal_prod.git/internal/domain/interfaces"
)

var (
	utc3Location      = time.FixedZone("UTC+3", 3*60*60)
	ErrInvalidUserID  = errors.New("user id must be a valid UUID")
	ErrInvalidWeekArg = errors.New("week_start must be YYYY-MM-DD")
)

type InsightsService struct {
	focusRepo    interfaces.IFocusSessionRepo
	goalRepo     interfaces.IGoalRepo
	taskRepo     interfaces.ITaskRepo
	questionRepo interfaces.IQuestionRepo
	now          func() time.Time
}

func NewInsightsService(
	focusRepo interfaces.IFocusSessionRepo,
	goalRepo interfaces.IGoalRepo,
	taskRepo interfaces.ITaskRepo,
) *InsightsService {
	return &InsightsService{
		focusRepo: focusRepo,
		goalRepo:  goalRepo,
		taskRepo:  taskRepo,
		now:       time.Now,
	}
}

func (s *InsightsService) WithQuestionRepo(questionRepo interfaces.IQuestionRepo) *InsightsService {
	s.questionRepo = questionRepo
	return s
}

func (s *InsightsService) GetWeeklyInsights(ctx context.Context, userID string, weekStartParam string) (*dtos.WeeklyInsightsResponse, error) {
	if _, err := uuid.Parse(userID); err != nil {
		return nil, ErrInvalidUserID
	}

	nowLocal := s.now().In(utc3Location)
	weekStart, err := resolveWeekStart(nowLocal, weekStartParam)
	if err != nil {
		return nil, err
	}
	weekEnd := weekStart.AddDate(0, 0, 7)
	prevWeekStart := weekStart.AddDate(0, 0, -7)

	// Query 30 days back (or earlier if prevWeekStart is older) in one call
	// so weekly totals, previous week delta, smart focus window, and streak
	// all come from a single range query.
	lookbackStart := startOfDay(nowLocal).AddDate(0, 0, -30)
	if prevWeekStart.Before(lookbackStart) {
		lookbackStart = prevWeekStart
	}
	queryEnd := weekEnd
	tomorrow := startOfDay(nowLocal).AddDate(0, 0, 1)
	if tomorrow.After(queryEnd) {
		queryEnd = tomorrow
	}

	sessions, err := s.focusRepo.ListByUserAndRange(ctx, userID, lookbackStart, queryEnd)
	if err != nil {
		return nil, err
	}

	goals, err := s.goalRepo.GetGoalByUserId(ctx, userID)
	if err != nil {
		return nil, err
	}

	goalIds := make([]string, 0, len(goals))
	for _, g := range goals {
		goalIds = append(goalIds, g.ID)
	}
	counts, err := s.goalRepo.GetTaskCountsByGoalIds(ctx, goalIds)
	if err != nil {
		return nil, err
	}

	var tasks []entities.Task
	tasksPtr, err := s.taskRepo.GetTaskByUserId(ctx, userID)
	if err == nil && tasksPtr != nil {
		tasks = *tasksPtr
	} else if err != nil && !errors.Is(err, interfaces.ErrNotFound) {
		return nil, err
	}

	// 1. Daily focus bars & weekly totals
	dayLabels := [7]string{"M", "T", "W", "T", "F", "S", "S"}
	dailySeconds := [7]int{}
	thisWeekTotal := 0
	prevWeekTotal := 0
	thisWeekPaused := 0
	thisWeekSwitches := 0
	thisWeekPauses := 0

	windowStartCutoff := startOfDay(nowLocal).AddDate(0, 0, -30)
	windowBuckets := [12]int{}

	activeDays := make(map[string]struct{})

	for _, sess := range sessions {
		if sess.Status != entities.FocusStatusCompleted {
			continue
		}
		started := sess.StartedAt.In(utc3Location)
		activeDays[dayKey(started)] = struct{}{}

		if !started.Before(windowStartCutoff) {
			windowBuckets[started.Hour()/2] += sess.FocusedSeconds
		}

		if !started.Before(weekStart) && started.Before(weekEnd) {
			idx := int(startOfDay(started).Sub(weekStart).Hours() / 24)
			if idx >= 0 && idx < 7 {
				dailySeconds[idx] += sess.FocusedSeconds
			}
			thisWeekTotal += sess.FocusedSeconds
			thisWeekPaused += sess.PausedSeconds
			thisWeekSwitches += sess.SwitchCount
			thisWeekPauses += sess.PauseCount
		} else if !started.Before(prevWeekStart) && started.Before(weekStart) {
			prevWeekTotal += sess.FocusedSeconds
		}
	}

	// Also count completed tasks toward streak and as fallback for Smart Focus Window.
	taskWindowBuckets := [12]int{}
	for _, t := range tasks {
		if t.Status != "completed" || t.CompletedTime.IsZero() {
			continue
		}
		completed := t.CompletedTime.In(utc3Location)
		activeDays[dayKey(completed)] = struct{}{}
		if !completed.Before(windowStartCutoff) {
			taskWindowBuckets[completed.Hour()/2]++
		}
	}

	daily := make([]dtos.DailyFocusPointDTO, 7)
	for i := 0; i < 7; i++ {
		d := weekStart.AddDate(0, 0, i)
		daily[i] = dtos.DailyFocusPointDTO{
			Date:           d.Format("2006-01-02"),
			DayLabel:       dayLabels[i],
			FocusedSeconds: dailySeconds[i],
		}
	}

	// 2. Week-over-week delta
	hasPrev := prevWeekTotal > 0
	deltaPct := 0
	if hasPrev {
		deltaPct = int(math.Round(float64(thisWeekTotal-prevWeekTotal) / float64(prevWeekTotal) * 100))
	} else if thisWeekTotal > 0 {
		deltaPct = 100
	}

	// 3. Goals completed summary
	countByGoal := make(map[string]entities.GoalTaskCounts, len(counts))
	for _, c := range counts {
		countByGoal[c.GoalID] = c
	}
	progressSum := 0
	remainingGoals := 0
	for _, g := range goals {
		c := countByGoal[g.ID]
		pct := goalusecase.ProgressFromTasks(c.Completed, c.Total)
		progressSum += pct
		if pct < 100 {
			remainingGoals++
		}
	}
	goalsCompletedPct := 0
	if len(goals) > 0 {
		goalsCompletedPct = int(math.Round(float64(progressSum) / float64(len(goals))))
	}

	// 4. Smart focus window (2-hour bucket)
	bestStart, bestEnd := pickBestWindow(windowBuckets, taskWindowBuckets)

	// 5. Session quality breakdown
	deepPct, switchPct, idlePct := computeQuality(thisWeekTotal, thisWeekPaused, thisWeekSwitches, thisWeekPauses)

	// 6. Streak
	streak := computeStreak(activeDays, nowLocal)

	// 7. Quiz verification analytics ("need to do more" when < 50% accuracy)
	var quizAccPct, quizAnswered, needsReview int
	quizAdvice := ""
	if s.questionRepo != nil {
		if qa, qErr := s.questionRepo.GetUserQuizAnalytics(ctx, userID); qErr == nil {
			quizAnswered = qa.AnsweredQuestions
			needsReview = qa.NeedsReviewTasks
			if qa.AnsweredQuestions > 0 {
				quizAccPct = int(math.Round(float64(qa.CorrectQuestions) / float64(qa.AnsweredQuestions) * 100))
			}
			if needsReview > 0 {
				unit := "task"
				if needsReview > 1 {
					unit = "tasks"
				}
				quizAdvice = fmt.Sprintf(
					"You need to do more on %d %s (scored under 50%%). Review the material and retake the Honest Check.",
					needsReview, unit,
				)
			} else if quizAnswered > 0 && quizAccPct < 50 {
				quizAdvice = "Your overall Honest Check accuracy is under 50%. Slow down and review before marking tasks done."
			}
		}
	}

	return &dtos.WeeklyInsightsResponse{
		WeekStart:                weekStart,
		WeekEnd:                  weekEnd.Add(-time.Second),
		StreakDays:               streak,
		TotalFocusSeconds:        thisWeekTotal,
		PreviousWeekFocusSeconds: prevWeekTotal,
		WeekOverWeekPct:          deltaPct,
		HasPreviousWeek:          hasPrev,
		DailyFocus:               daily,
		GoalsCompletedPct:        goalsCompletedPct,
		ActiveGoalsCount:         len(goals),
		RemainingGoalsCount:      remainingGoals,
		BestWindowStartHour:      bestStart,
		BestWindowEndHour:        bestEnd,
		DeepWorkPct:              deepPct,
		TaskSwitchingPct:         switchPct,
		IdleTimePct:              idlePct,
		QuizAccuracyPct:          quizAccPct,
		QuizAnsweredCount:        quizAnswered,
		NeedsReviewTasksCount:    needsReview,
		QuizAdvice:               quizAdvice,
	}, nil
}

func resolveWeekStart(nowLocal time.Time, param string) (time.Time, error) {
	if param != "" {
		parsed, err := time.ParseInLocation("2006-01-02", param, utc3Location)
		if err != nil {
			return time.Time{}, ErrInvalidWeekArg
		}
		return mondayOf(parsed), nil
	}
	return mondayOf(nowLocal), nil
}

func mondayOf(t time.Time) time.Time {
	d := startOfDay(t)
	offset := (int(d.Weekday()) + 6) % 7 // Monday = 0, Sunday = 6
	return d.AddDate(0, 0, -offset)
}

func startOfDay(t time.Time) time.Time {
	return time.Date(t.Year(), t.Month(), t.Day(), 0, 0, 0, 0, t.Location())
}

func dayKey(t time.Time) string {
	return t.Format("2006-01-02")
}

func computeStreak(activeDays map[string]struct{}, nowLocal time.Time) int {
	cursor := startOfDay(nowLocal)
	if _, ok := activeDays[dayKey(cursor)]; !ok {
		cursor = cursor.AddDate(0, 0, -1)
	}
	streak := 0
	for {
		if _, ok := activeDays[dayKey(cursor)]; !ok {
			break
		}
		streak++
		cursor = cursor.AddDate(0, 0, -1)
	}
	return streak
}

func pickBestWindow(sessionBuckets [12]int, taskBuckets [12]int) (*int, *int) {
	buckets := sessionBuckets
	hasData := false
	for _, v := range buckets {
		if v > 0 {
			hasData = true
			break
		}
	}
	if !hasData {
		buckets = taskBuckets
		for _, v := range buckets {
			if v > 0 {
				hasData = true
				break
			}
		}
	}
	if !hasData {
		return nil, nil
	}

	best := 0
	for i := 1; i < len(buckets); i++ {
		if buckets[i] > buckets[best] {
			best = i
		}
	}
	start := best * 2
	end := (start + 2) % 24
	return &start, &end
}

func computeQuality(focusedSec, pausedSec, switches, pauses int) (deepPct, switchPct, idlePct int) {
	total := focusedSec + pausedSec
	if total <= 0 {
		return 0, 0, 0
	}

	var switchSec int
	if switches > 0 {
		switchSec = switches * 120
	} else {
		switchSec = pauses * 60
	}
	if switchSec > focusedSec {
		switchSec = focusedSec
	}
	deepSec := focusedSec - switchSec

	idlePct = int(math.Round(float64(pausedSec) / float64(total) * 100))
	switchPct = int(math.Round(float64(switchSec) / float64(total) * 100))
	deepPct = 100 - idlePct - switchPct
	if deepPct < 0 {
		deepPct = 0
	}
	// Keep integer percentages summing cleanly to 100.
	if deepSec == 0 && deepPct > 0 {
		idlePct += deepPct
		deepPct = 0
	}
	return deepPct, switchPct, idlePct
}
