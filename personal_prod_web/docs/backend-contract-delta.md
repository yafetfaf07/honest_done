# Backend Contract Delta

This web client is intentionally scoped to `personal_prod_web`. Unsupported capabilities use typed fixtures until the backend contract is extended.

## Required additions

- `POST /user/oauth/:provider`
- `PATCH /user/me` for `core_why` and `persona`
- `GET|POST /devices` and `DELETE /devices/:id`
- `PATCH /task/:id/state`
- `POST /task/:id/verify`
- `POST /verification/:id/submit`
- `GET /streak` and `POST /streak/shield`
- `GET /push/key` and `POST /push/subscribe`
- `POST /sessions` and `POST /sessions/:id/events`

## New fields

- Task: `description`, `estimated_duration_minutes`, `topic_category`, `verification_type`, `state`, `verification`
- Goal: `category`
- User: `core_why`, `persona`

## Current client workarounds

- Empty `GET /task/getTask` returns `404`; the client treats it as an empty list.
- Empty `GET /goal/getGoal` returns `200 []`.
- Logout does not clear the refresh cookie; the client clears in-memory session state locally.
- `GET /question/getQuestion/:id` exposes `is_correct`; the client never reads that field before submission.
- Reminder WebSocket events use `{ type, task_id, title, message, schedule_time, timestamp }`.
- Browser API calls require exact-origin CORS, `Access-Control-Allow-Credentials: true`, and `credentials: "include"`. Until then, development should use a same-origin proxy.

## Fixture boundary

Focus sessions, distraction events, streaks, verification grading, push subscriptions, devices, persona settings, and Core Why updates currently use deterministic fixture-backed shapes. The API client should preserve these shapes when the corresponding endpoints become available.
