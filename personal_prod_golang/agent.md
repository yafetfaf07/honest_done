# agent.md — personal_prod_golang

Guidance for AI agents working on this backend. Read this before changing code.

## 1. What this service is

A productivity backend: users create **Goals**, schedule **Tasks** under goals, attach multiple-choice **Questions** to tasks, and receive **WebSocket reminders** 5 minutes before a task starts. It serves the Flutter client in `../personal_prod_flutter`.

- Module: `github.com/yafetfaf07/personal_prod.git` (note the `.git` suffix — it is part of every import path)
- Go: `go 1.25.0` in go.mod
- HTTP: Gin (`gin-gonic/gin`)
- DB: PostgreSQL via GORM (`gorm.io/gorm`, `gorm.io/driver/postgres`, pgx v5 underneath)
- Cache: Redis (`redis/go-redis/v9`)
- Auth: JWT HS256 (`golang-jwt/jwt` v3), bcrypt (`golang.org/x/crypto/bcrypt`)
- Realtime: `gorilla/websocket`
- IDs: `google/uuid` (v4, generated in Go, not by the DB)
- Config: `joho/godotenv`

## 2. Commands

Run from `personal_prod_golang/`.

| Purpose | Command |
|---|---|
| Start Postgres (host port **5433**) + Redis (host port **6380**) | `docker compose up -d` |
| Hot reload dev server | `air` (uses `air.toml`, builds `./cmd/api` into `./tmp/main`) |
| Run once | `go run ./cmd/api` |
| Build | `go build ./...` |
| Vet | `go vet ./...` |
| Test | `go test ./...` |

After any change, `go build ./...`, `go vet ./...` and `go test ./...` must all pass.

Environment variables (read by `internal/config/config.go`): `DATABASE_URL`, `REDIS_ADDR`, `PORT`, `JWT_SECRET`. `config.Load()` walks up from the working directory to find the nearest `.env`. **Never print or commit `.env`**; it is gitignored. No values are validated — an empty `JWT_SECRET` signs tokens with an empty key.

`../api_test.js` and `../write_api_test.mjs` are k6 load tests. `api_test.js` defaults `BASE_URL` to the **production domain** — never run it without setting `BASE_URL` to a local server.

## 3. Architecture

Clean/Hexagonal layering. Dependencies are supposed to point inward: `infrastructure → application → domain`.

```
cmd/api/main.go                     Composition root: manual DI, wires everything, starts scheduler + Gin
internal/
  config/                           Env loading (Config struct)
  domain/                           Innermost layer — stdlib only
    entities/                       Plain structs, string IDs, no tags (User, Goal, Task, Question, QuestionOption, GoalTaskCounts)
    interfaces/                     Repository ports (IUserRepo, IGoalRepo, ITaskRepo, IQuestionRepo) + shared sentinels (ErrNotFound, ErrForbidden)
  application/
    dtos/                           Request/response structs with json + binding tags; task status constants
    usecases/<aggregate>/           Business logic; one *Service per aggregate, one file per use case
      goal/  question/  task/  user/   (all declare `package usecases`)
    services/                       Cross-cutting app services (NotificationService — reminder scheduler)
  infrastructure/
    database/                       Connect() (GORM + AutoMigrate + pool), InitRedis()
      db_models/                    GORM models (package `dbmodels`), *DB suffix, embed GormModel
    repository/                     GORM implementations of domain interfaces
    security/                       Bcrypt hasher, JWTService
    http/
      router/                       All route registration (SetupRouter)
      middleware/                   AuthMiddleWare, RedisCacheMiddleWare, CacheKey()
      handlers/                     Gin handlers + WebSocket ConnectionManager/WsHandler
    migrations/                     Empty placeholder — schema is managed by AutoMigrate
```

### Request flow

```
Gin route (router.go)
 → AuthMiddleWare (sets "user_id" on gin.Context)
 → [RedisCacheMiddleWare for cached GETs]
 → Handler: bind DTO, 5s context timeout, call service, map error → HTTP status, invalidate cache
 → Usecase service: validate, check ownership, map DTO → entity, call repo interface
 → Repository: map entity → dbmodel, GORM query, map dbmodel → entity, translate errors
```

Mapping boundaries are strict: **handlers only see DTOs, usecases see DTOs + entities, repositories see entities + db models.** Never return a `dbmodels.*` or `entities.*` type from a handler.

### Data model and ownership

```
users 1──* goals 1──* todo_tasks 1──* questions 1──* question_options
                                         selected_question_options (model exists, unused)
```

- Tasks have **no user_id**. Ownership is always resolved `task → goal → user` (JOIN on goals).
- Every mutation on a goal/task must verify ownership in the **usecase** via `GetUserIdByGoalId` / `GetUserIdByTaskId` and return an `ErrXForbidden` sentinel (→ 403).
- All models embed `GormModel` (UUID PK, timestamps, `DeletedAt`) → deletes are **soft deletes**.
- There are no `ON DELETE CASCADE` constraints. Deletes cascade manually inside a transaction in the repo: options → questions → tasks → goal.
- Unique partial indexes: `users.email` (where not deleted), `(goal_id, schedule_time)` on tasks (where not deleted).
- Goal `progress` column is never written. Progress is derived at read time from task counts (`GetTaskCountsByGoalIds` + `ProgressFromTasks`).

### HTTP API (all under `/api/v1`)

| Method | Path | Auth | Cache | Handler |
|---|---|---|---|---|
| GET | `/ping` (root, no prefix) | – | – | inline |
| GET | `/ws` | ✔ | – | WsHandler.Connect |
| POST | `/user/register` | – | – | Register |
| POST | `/user/login` | – | – | Login |
| POST | `/user/refresh` | cookie/body | – | Refresh |
| POST | `/user/logout` | – | – | Logout |
| GET | `/user/me` | ✔ | – | Me |
| POST | `/task/create/:goal_id` | ✔ | invalidates | AddTaskHandler |
| GET | `/task/getTask` | ✔ | 5 min | GetTaskByUserIdHandler |
| PATCH | `/task/:id/complete` | ✔ | invalidates | CompleteTaskHandler |
| PATCH | `/task/:id/uncomplete` | ✔ | invalidates | UncompleteTaskHandler |
| DELETE | `/task/:id` | ✔ | invalidates | DeleteTaskHandler |
| POST | `/goal/create` | ✔ | invalidates | AddGoalHandler |
| GET | `/goal/getGoal` | ✔ | 5 min | GetGoalsByUserIdHandler |
| DELETE | `/goal/:id` | ✔ | invalidates | DeleteGoalHandler |
| POST | `/question/create/:id` (task id) | ✔ | invalidates | AddQuestion |
| GET | `/question/getQuestion/:id` (task id) | ✔ | 5 min | GetQuestionsByTodoId |

Keep the existing path style (`/create`, `/getGoal`) for consistency with the Flutter client; do not rename routes without updating the client.

## 4. Conventions to follow

### Naming and packages
- Repo interface: `I<Name>Repo` in `domain/interfaces/I<name>_repo.go`.
- Repo impl: unexported struct `<name>Repository`, exported constructor `New<Name>Repo(db *gorm.DB) *<name>Repository`.
- Service: `<Name>Service` with `New<Name>Service(...)`, defined in the aggregate's create file; additional use cases are methods in separate files (`get_*.go`, `delete_*.go`, `update_*.go`).
- All usecase packages are `package usecases`; import with an alias (`goalusecase`, `taskusecase` in main; `usecase` in handlers).
- DB models: `<Name>DB` in package `dbmodels`, embed `GormModel`, define `TableName()`.
- Handler: `<Name>Handler` struct holding a `*usecase.<Name>Service`; each endpoint is a method **returning `gin.HandlerFunc`** (closure). Dependencies like `*redis.Client` are passed as method arguments from the router.
- Comments explain *why* (often referencing the bug a line fixes). Preserve that style; don't delete those comments.

### Handlers
- Start with `ctx, cancel := context.WithTimeout(c.Request.Context(), 5*time.Second); defer cancel()`.
- User id: `c.GetString("user_id")` (set by `AuthMiddleWare`). Never take a user id from query/body/path.
- Bind with `c.ShouldBindBodyWithJSON(&req)`; 400 on failure.
- Parse path UUIDs with `uuid.Parse` → 400 on failure.
- Map errors with `switch { case errors.Is(err, usecase.ErrX): ... }`. Error body is always `gin.H{"error": msg}`.
- Status mapping in use: 400 validation, 401 auth, 403 not-owner, 404 not found, 409 conflict (duplicate email, schedule clash), 500 default, 201 create, 200 read/update.
- Empty lists: goals return `200 []`. (Tasks currently return 404 on empty — see §6.)

### Use cases
- Validate inputs, parse UUIDs, enforce ownership, then call the repo.
- Declare sentinel errors as package-level `var ErrX = errors.New(...)` at the top of the file that uses them. Handlers match them with `errors.Is`.
- Construct response DTOs here (entity → DTO). Set defaults explicitly (e.g. `Status: dtos.TaskStatusPending`) instead of relying on DB defaults.

### Repositories
- Always `db.WithContext(ctx)`.
- Generate IDs in Go: `model.ID = uuid.New()` before `Create` (GormModel has no DB default).
- Translate `gorm.ErrRecordNotFound` → `interfaces.ErrNotFound`. Never leak GORM errors to callers as a type contract.
- Unique violations: use `isUniqueViolation(err)` (SQLSTATE 23505) in `task_repo.go`.
- Multi-table writes/deletes go in `db.Transaction(func(tx *gorm.DB) error {...})`.
- Use `uuid.Parse`, never `uuid.MustParse` (panics).

### Caching (Redis)
- Cached GET routes use `middleware.RedisCacheMiddleWare(redisClient, 5*time.Minute)` placed **after** `authMiddleware`.
- Key format: `middleware.CacheKey(userId, path)` = `cache:<userId>:<URL path>`. Keys must be per-user.
- Only 200 responses are cached.
- **Every mutation must invalidate every cached view it affects.** Task mutations invalidate both task and goal lists (`invalidateTaskCache`) because goal progress depends on tasks. Path constants `taskListCachePath` / `goalListCachePath` live in `handlers/task_handler.go`; reuse them.
- Parameterised paths must be expanded when invalidating (e.g. `"/api/v1/question/getQuestion/" + taskId`).
- Cache invalidation failure is logged, not returned.

### Auth
- Access token: 15 min, claims `user_id`, `token_type: "access"`, sent as `Authorization: Bearer <token>`.
- Refresh token: 7 days, `token_type: "refresh"`, set as http-only cookie scoped to path `/api/v1/user/refresh`; native clients may send `{"refresh_token": ...}` in the body. Refresh rotates both tokens.
- `ValidateToken(token, expectedType)` must always be called with the expected type.
- Login errors are always a flat 401 `"invalid email or password"` (no user enumeration).
- Emails are lowercased + trimmed on register and login. Password length 8–72 (bcrypt limit).

### Time handling
- Store and compare in UTC. Repos convert to `.UTC()` on write and read.
- `TodoTaskDB` has `BeforeSave`/`AfterFind` hooks converting to a fixed UTC+3 zone. This changes only the location, not the instant — keep comparisons instant-based. Outgoing notification payloads use UTC.

### WebSocket & reminders
- `GET /api/v1/ws` is authenticated; user id comes from the token.
- `ConnectionManager` keeps **one connection per user** (new one replaces old). Use `RemoveConnectionIf` on disconnect, never unconditional `RemoveConnection`.
- All writes go through `ClientConnection.WriteJSON` / `WriteMessage` (mutex) — gorilla allows one writer at a time.
- `NotificationService.StartTaskReminderScheduler` ticks every **10 s** (the comment says "every minute"; the code is authoritative), finds non-completed tasks scheduled in the next 5 min, resolves the owner, pushes `{"type":"task_reminder", ...}`. Dedupe is an in-memory map (lost on restart, never pruned).

### Schema changes
- No migration files. New models must be added to the `AutoMigrate` list in `infrastructure/database/postgres.go`.
- AutoMigrate adds columns/indexes but never drops or alters types safely. For destructive changes, raise it with the user rather than improvising.

### Tests
- Existing tests are table-driven, stdlib `testing` only, placed next to the code (`progress_test.go`, `config_test.go`, `redis_middleware_test.go`). No mocks/DB tests exist.
- For usecase tests, write hand-rolled fakes implementing the `interfaces.I*Repo` interfaces. Do not add a mocking library without asking.
- Add a regression test when fixing a bug, matching the existing comment style ("Regression guard for ...").

## 5. Recipes

### Add an endpoint to an existing aggregate
1. DTO(s) in `application/dtos/<aggregate>.go`.
2. If new data access is needed: add method to `domain/interfaces/I<aggregate>_repo.go`, implement in `infrastructure/repository/<aggregate>_repo.go`.
3. New file `application/usecases/<aggregate>/<verb>_<noun>.go` with a method on the existing service + sentinel errors. Enforce ownership.
4. Handler method in `infrastructure/http/handlers/<aggregate>_handler.go` returning `gin.HandlerFunc`.
5. Register in `router.go` with `authMiddleware` (and cache middleware for GETs / invalidation for mutations).
6. Build, vet, test.

### Add a new aggregate
1. `domain/entities/<name>.go`
2. `domain/interfaces/I<name>_repo.go`
3. `infrastructure/database/db_models/<name>_db.go` (+ `TableName()`), add to `AutoMigrate`
4. `infrastructure/repository/<name>_repo.go`
5. `application/dtos/<name>.go`
6. `application/usecases/<name>/create_<name>.go` (service + constructor) and further use-case files
7. `infrastructure/http/handlers/<name>_handler.go`
8. Add handler param to `router.SetupRouter` and a route group `/api/v1/<name>`
9. Wire repo → service → handler in `cmd/api/main.go`

## 6. Known deviations and issues

Found by reading the code (build, vet and tests pass). Don't copy these patterns into new code. Only fix them when the task calls for it, or after asking the user.

Layering violations:
- `repository/task_repo.go` imports `application/usecases/task` (for `ErrScheduleTimeConflict`, `ErrTaskNotFound`) and `application/dtos`. That makes infrastructure depend on usecases. New sentinels belong in `domain/interfaces/errors.go`.
- `usecases/user` depends on the concrete `security.Bcrypt` / `*security.JWTService` instead of domain interfaces.
- `application/services/notification_service.go` imports `infrastructure/http/handlers` for `ConnectionManager`. A `Notifier` interface in the domain/application layer would fix this.
- No compile-time interface assertions. When you touch a repo, add `var _ interfaces.IXRepo = (*xRepository)(nil)`.

Correctness and security:
- **Table name mismatch (unverified at runtime):** `TodoTaskDB` and `QuestionDB` have no `TableName()`. GORM's default naming gives `todo_task_dbs` / `question_dbs`, but the raw SQL in `task_repo.go` joins on `todo_tasks`. Check this against the live DB before you touch these queries.
- **Question endpoints have no ownership checks.** Any authenticated user can add or read questions on any task, and GET returns `is_correct`, which reveals the answers.
- **Logout doesn't clear the refresh cookie.** It clears path `/`, but the cookie was set on `/api/v1/user/refresh`.
- An invalid (non-UUID) task id on PATCH/DELETE `/task/:id` probably reaches Postgres and comes back as a 500 instead of a 400.
- Deleting a task or goal does not invalidate the cached `getQuestion/:taskId` entries.
- The cookie has `Secure=false`, and WebSocket `CheckOrigin` always returns true.
- Duplicate sentinels: `ErrGoalForbidden` / `ErrGoalIdEmpty` exist in both the goal and task usecase packages, and `UserIdInvalidError` has different messages in goal and task.
- Inconsistent empty responses: goals return `200 []`, tasks return `404`. The Flutter client may depend on this, so check before changing.
- GORM logger runs at `Info`, which logs every SQL statement. Redis being unreachable at startup is fatal.
- `golang-jwt/jwt` v3 is deprecated (v5 is current). Don't upgrade without asking.

## 7. Rules for agents

- Respect the layer boundaries in §3 for new code, even where existing code breaks them.
- Every new authenticated route takes the user id from the context, not from the request.
- Every new mutation enforces ownership and invalidates the affected caches.
- Keep the DTO / entity / db-model mapping split.
- Don't run `docker compose down -v`, drop tables, or run load tests against production without explicit user approval.
- Don't read, print or commit `.env`.
- Ask before adding a new dependency, and pin the exact version.
