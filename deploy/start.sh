#!/bin/sh
# Container entrypoint: migrate, then run AI Service (internal) and the API
# (public). If either process exits, stop the other and exit non-zero so the
# platform restarts the container.
set -eu

: "${PORT:=10000}"
export AI_SERVICE_PORT="${AI_SERVICE_PORT:-8081}"
export AI_SERVICE_URL="${AI_SERVICE_URL:-http://127.0.0.1:${AI_SERVICE_PORT}}"

/app/bin/migrate

(cd /app/ai-service && exec node src/server.js) &
ai_pid=$!

APP_ADDR="0.0.0.0:${PORT}" /app/bin/api &
api_pid=$!

stopping=0
stop() {
  stopping=1
  kill -TERM "$ai_pid" "$api_pid" 2>/dev/null || true
}
trap stop TERM INT

while kill -0 "$ai_pid" 2>/dev/null && kill -0 "$api_pid" 2>/dev/null; do
  sleep 2
done

kill -TERM "$ai_pid" "$api_pid" 2>/dev/null || true
wait || true
[ "$stopping" -eq 1 ] && exit 0
echo "Proses AI Service atau API berhenti; container dihentikan." >&2
exit 1
