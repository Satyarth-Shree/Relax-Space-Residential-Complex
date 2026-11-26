#!/usr/bin/env bash
# Starts the Relax Space system: backend (FastAPI, :8002) and frontend (:8001).
# The backend's CORS middleware allows cross-origin calls from :8001, so the
# frontend is served as plain static files -- no proxy needed.

set -u

ROOT="$(cd "$(dirname "$0")" && pwd)"
PYTHON="YOUR_PYTHON_VENV_PATH"
LOG_DIR="$ROOT/logs"
mkdir -p "$LOG_DIR"

if [ ! -x "$PYTHON" ]; then
    echo "Error: venv python not found at $PYTHON" >&2
    exit 1
fi

# ---------- Stop anything already running from a previous start ----------
"$ROOT/stop_system.sh" >/dev/null 2>&1

# ---------- Wait for ports 8001/8002 to be free ----------
# stop_system.sh may have caught a stale server only at the port level, and a
# killed process may take a moment to release its listening socket. Starting
# while a port is busy would crash the new server with "Address already in use".
port_busy() {
    ss -ltn 2>/dev/null | grep -q "[:.]$1 "
}

for port in 8001 8002; do
    for _ in 1 2 3 4 5 6 7 8 9 10; do
        port_busy "$port" || break
        sleep 0.3
    done
    if port_busy "$port"; then
        echo "Error: port $port is still in use; refusing to start." >&2
        echo "Run ./stop_system.sh or free port $port manually." >&2
        exit 1
    fi
done

# ---------- Backend ----------
# NOTE: nohup must be launched directly (not inside a cd && nohup (...) compound),
# otherwise $! captures the pid of an intermediate shell wrapper, not the server.
echo "Starting backend on 127.0.0.1:8002 ..."
cd "$ROOT/backend"
nohup "$PYTHON" -m uvicorn main:app --host 127.0.0.1 --port 8002 \
    >"$LOG_DIR/backend.log" 2>&1 &
echo $! >"$LOG_DIR/backend.pid"

# ---------- Frontend ----------
echo "Starting frontend on 127.0.0.1:8001 ..."
nohup "$PYTHON" -m http.server 8001 --bind 127.0.0.1 --directory "$ROOT/frontend" \
    >"$LOG_DIR/frontend.log" 2>&1 &
echo $! >"$LOG_DIR/frontend.pid"

sleep 2

# ---------- Verify both servers actually came up ----------
start_failed=0
for port in 8002 8001; do
    if port_busy "$port"; then
        echo "OK: server is listening on port $port"
    else
        echo "Error: nothing is listening on port $port — startup failed." >&2
        start_failed=1
    fi
done

if [ "$start_failed" -ne 0 ]; then
    echo "-------- last log lines --------" >&2
    tail -n 15 "$LOG_DIR/backend.log"  "$LOG_DIR/frontend.log" 2>/dev/null >&2
    exit 1
fi

echo "Backend  -> http://127.0.0.1:8002   (pid $(cat "$LOG_DIR/backend.pid" 2>/dev/null))"
echo "Frontend -> http://127.0.0.1:8001   (pid $(cat "$LOG_DIR/frontend.pid" 2>/dev/null))"
echo "Logs are in $LOG_DIR"
