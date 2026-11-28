package middleware

import "testing"

func TestCacheKeyIsScopedByUser(t *testing.T) {
	goalPath := "/api/v1/goal/getGoal"

	first := CacheKey("user-a", goalPath)
	second := CacheKey("user-b", goalPath)

	// The single goal list path is shared by every account, so a key built from
	// the path alone would serve one user's goals to another. Regression guard
	// for that cross-user leak.
	if first == second {
		t.Fatalf("cache keys collided across users: both were %q", first)
	}

	if got, want := first, "cache:user-a:"+goalPath; got != want {
		t.Errorf("CacheKey() = %q, want %q", got, want)
	}
}

func TestCacheKeyIsStableForSameUserAndPath(t *testing.T) {
	path := "/api/v1/task/getTask"

	if CacheKey("user-a", path) != CacheKey("user-a", path) {
		t.Fatal("CacheKey must be deterministic so invalidation can target it")
	}
}

func TestCacheKeyDistinguishesPaths(t *testing.T) {
	user := "user-a"

	if CacheKey(user, "/api/v1/goal/getGoal") == CacheKey(user, "/api/v1/task/getTask") {
		t.Fatal("different endpoints must not share a cache key")
	}
}
