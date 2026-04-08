#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_ROOT="$SCRIPT_DIR"
BACKEND_ROOT="${BACKEND_ROOT:-$(cd "$SCRIPT_DIR/.." && pwd)}"
POLYGON_URL="${POLYGON_URL:-http://127.0.0.1:18000}"
PID_FILE="$APP_ROOT/.polygon.pid"
LOG_FILE="$APP_ROOT/.polygon.log"
BIN_FILE="$APP_ROOT/.polygon.bin"

if curl -fsS "$POLYGON_URL/health" >/dev/null 2>&1; then
	echo "polygon already running at $POLYGON_URL"
	exit 0
fi

echo "Starting polygon from $BACKEND_ROOT"
(
	cd "$BACKEND_ROOT"
	go build -o "$BIN_FILE" ./polygon
	nohup "$BIN_FILE" --http-addr "${POLYGON_URL#http://}" >"$LOG_FILE" 2>&1 < /dev/null &
	echo $! >"$PID_FILE"
)

for _ in $(seq 1 40); do
	if curl -fsS "$POLYGON_URL/health" >/dev/null 2>&1; then
		echo "polygon ready at $POLYGON_URL"
		exit 0
	fi
	sleep 0.5
done

echo "polygon failed to start; see $LOG_FILE" >&2
exit 1
