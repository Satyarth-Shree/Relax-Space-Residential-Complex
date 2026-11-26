#!/usr/bin/env bash
# Starts the Relax Space maintenance page on 127.0.0.1:8001.
# Use this while the main system is taken down for maintenance, so visitors
# typing the domain see a proper maintenance page instead of an ugly error.

set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
MAINT_DIR="$(cd "$(dirname "$0")" && pwd)"
PYTHON="YOUR_PYTHON_VENV_PATH"
LOG_DIR="$ROOT/logs"
PID_FILE="$LOG_DIR/maintenance.pid"
mkdir -p "$LOG_DIR"

if [ ! -x "$PYTHON" ]; then
    echo "Error: venv python not found at $PYTHON" >&2
    exit 1
fi

# ---------- Stop anything already listening on 8001 ----------
if [ -f "$PID_FILE" ]; then
    kill "$(cat "$PID_FILE")" >/dev/null 2>&1 || true
    rm -f "$PID_FILE"
fi

port_busy() {
    ss -ltn 2>/dev/null | grep -q "[:.]8001 "
}

if port_busy; then
    echo "Port 8001 is busy; waiting for it to be released..."
    for _ in 1 2 3 4 5 6 7 8 9 10; do
        port_busy || break
        sleep 0.3
    done
    if port_busy; then
        echo "Error: port 8001 is still in use; refusing to start." >&2
        echo "Free port 8001 manually first." >&2
        exit 1
    fi
fi

# ---------- Maintenance page ----------
echo "Starting maintenance page on 127.0.0.1:8001 ..."
nohup "$PYTHON" -m http.server 8001 --bind 127.0.0.1 --directory "$MAINT_DIR" \
    >"$LOG_DIR/maintenance.log" 2>&1 &
echo $! >"$PID_FILE"

sleep 2

# ---------- Verify the server actually came up ----------
if port_busy; then
    echo "OK: maintenance page is listening on port 8001"
    echo "Maintenance page -> http://127.0.0.1:8001   (pid $(cat "$PID_FILE" 2>/dev/null))"
    echo "Log is in $LOG_DIR/maintenance.log"
else
    echo "Error: nothing is listening on port 8001 — startup failed." >&2
    echo "-------- last log lines --------" >&2
    tail -n 15 "$LOG_DIR/maintenance.log" 2>/dev/null >&2
    exit 1
fi
