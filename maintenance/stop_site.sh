#!/usr/bin/env bash
# Stops the Relax Space maintenance page running on 127.0.0.1:8001.
# Counterpart to start_site.sh in this directory.

set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LOG_DIR="$ROOT/logs"
PID_FILE="$LOG_DIR/maintenance.pid"

port_busy() {
    ss -ltn 2>/dev/null | grep -q "[:.]8001 "
}

# ---------- Stop the recorded server, if any ----------
if [ -f "$PID_FILE" ]; then
    PID="$(cat "$PID_FILE")"
    if kill "$PID" >/dev/null 2>&1; then
        echo "Sent TERM to maintenance server (pid $PID), waiting for it to exit..."
        for _ in 1 2 3 4 5 6 7 8 9 10; do
            kill -0 "$PID" >/dev/null 2>&1 || break
            sleep 0.3
        done
        # Escalate if it is still alive
        if kill -0 "$PID" >/dev/null 2>&1; then
            echo "Still running; sending KILL."
            kill -9 "$PID" >/dev/null 2>&1 || true
        fi
        echo "OK: maintenance server (pid $PID) stopped."
    else
        echo "No live process with pid $PID (already stopped?)."
    fi
    rm -f "$PID_FILE"
else
    echo "No pid file at $PID_FILE."
fi

# ---------- Make sure port 8001 is actually free ----------
if port_busy; then
    echo "Warning: something is still listening on port 8001." >&2
    echo "Listeners:" >&2
    ss -ltnp 2>/dev/null | grep "[:.]8001 " >&2 || true
    exit 1
fi

echo "OK: port 8001 is free; site is stopped."
