# HTTP API contract

The server binds `0.0.0.0:3000` inside the development container. Compose does
not publish it by default; VS Code forwards port 3000. Automated tests publish
or access it only within owned, isolated resources.

All JSON endpoints return `application/json`. Unexpected database details are
never included in client errors.

## Endpoints

### `GET /`

Returns the static responsive playground (`200 text/html`). The page loads only
same-origin CSS, JavaScript, and API requests under a restrictive Content
Security Policy.

### `GET /api/hello`

`200`:

```json
{ "greeting": "Hello, Developer!", "service": "devenv-hello-world" }
```

### `GET /api/info`

`200` with safe runtime data:

```json
{
  "name": "devenv-hello-world",
  "version": "0.1.0",
  "environment": "development",
  "nodeVersion": "v26.13.1",
  "platform": "linux",
  "architecture": "x64",
  "uptimeSeconds": 42
}
```

Values are examples except the name/version contract. No environment dump,
credential, account identity, or absolute host path is returned.

### `GET /api/health/live`

`200` while the HTTP process serves requests, independently of MySQL:

```json
{ "status": "alive", "service": "devenv-hello-world", "version": "0.1.0" }
```

### `GET /api/health/ready`

`200` when MySQL and the demo counter row are usable:

```json
{ "status": "ready", "database": "available" }
```

`503` on a dependency or schema failure:

```json
{
  "status": "not_ready",
  "database": "unavailable",
  "reason": "database dependency is unavailable"
}
```

### `GET /api/counter`

`200`: `{ "counter": 7 }` where the value is a non-negative integer.

### `POST /api/counter/increment`

Atomically increments the shared `demo` row using MySQL `LAST_INSERT_ID` on one
connection, avoiding lost updates. `200`: `{ "counter": 8 }`.

Both counter endpoints return this controlled `503` contract when MySQL cannot
serve the request:

```json
{
  "error": {
    "code": "DATABASE_UNAVAILABLE",
    "message": "The counter is temporarily unavailable."
  }
}
```

## Timeouts and recovery

HTTP request, database connect, and query operations have bounded defaults.
The application can start with initialization deferred when MySQL is down;
liveness remains `200`, readiness becomes `503`, and the existing pool recovers
after MySQL returns without an image rebuild or application restart.
