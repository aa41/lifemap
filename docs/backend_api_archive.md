# Backend API Archive

## Purpose
This file archives candidate backend interfaces for phase two. MVP code should target these contracts through service abstractions but remain locally functional without a server.

## Candidate Endpoints

### Auth
- `POST /v1/auth/guest`
- `POST /v1/auth/wechat/start`
- `POST /v1/auth/wechat/callback`
- `POST /v1/auth/logout`

### User
- `GET /v1/me`
- `PATCH /v1/me/settings`
- `GET /v1/me/vip`

### Habits
- `GET /v1/habits`
- `POST /v1/habits`
- `PATCH /v1/habits/{habitId}`
- `POST /v1/habits/{habitId}/logs`

### Check-ins
- `GET /v1/checkins`
- `POST /v1/checkins`
- `POST /v1/checkins/{checkinId}/photos`

### Running
- `POST /v1/run-sessions`
- `PATCH /v1/run-sessions/{sessionId}`
- `POST /v1/run-sessions/{sessionId}/points`

### Sleep
- `GET /v1/sleep-entries`
- `POST /v1/sleep-entries`

### Notes
- `GET /v1/notes`
- `POST /v1/notes`
- `PATCH /v1/notes/{noteId}`

### AI
- `POST /v1/ai/recap`
- `POST /v1/ai/comic`

## Data Principles
- Server should be optional for basic capture flows.
- Client-generated IDs should be acceptable for offline-first sync.
- Media upload should support batched image moments and generated comic assets.
