package repository

import (
	"testing"

	"github.com/jackc/pgx/v5/pgconn"
)

func TestIsScheduleTimeConflict(t *testing.T) {
	tests := []struct {
		name string
		err  error
		want bool
	}{
		{
			name: "goal schedule unique index",
			err: &pgconn.PgError{
				Code:           "23505",
				ConstraintName: "idx_goal_schedule",
			},
			want: true,
		},
		{
			name: "primary key violation is not a schedule conflict",
			err: &pgconn.PgError{
				Code:           "23505",
				ConstraintName: "todo_task_dbs_pkey",
			},
			want: false,
		},
		{
			name: "non-unique database error",
			err: &pgconn.PgError{
				Code:           "23503",
				ConstraintName: "todo_task_dbs_goal_id_fkey",
			},
			want: false,
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			if got := isScheduleTimeConflict(tt.err); got != tt.want {
				t.Fatalf("isScheduleTimeConflict() = %v, want %v", got, tt.want)
			}
		})
	}
}
