#!/usr/bin/env bash
# Stops both the backend and frontend started by start_system.sh.

set -u

ROOT="$(cd "$(dirname "$0")" && pwd)"
LOG_DIR="$ROOT/logs"
PYTHON="YOUR_PYTHON_VENV_PATH"

stopped=0
for name in frontend backend; do
    pid_file="$LOG_DIR/$name.pid"
    if [ ! -f "$pid_file" ]; then
        continue
    fi
    pid="$(cat "$pid_file")"

    if kill "$pid" 2>/dev/null; then
        # Give it a moment to exit, then escalate if still alive
        for _ in 1 2 3 4 5; do
            kill -0 "$pid" 2>/dev/null || break
            sleep 0.4
        done
        kill -0 "$pid" 2>/dev/null && kill -9 "$pid" 2>/dev/null
        echo "Stopped $name (pid $pid)"
        stopped=1
    else
        echo "Saved pid $pid for $name is not running."
    fi
    rm -f "$pid_file"
done

# Fallback: catch any processes the pid files missed
if pgrep -f "uvicorn main:app" >/dev/null 2>&1; then
    pkill -f "uvicorn main:app" 2>/dev/null
    echo "Stopped backend (matched by process name)"
    stopped=1
fi

if pgrep -f "http\.server 8001" >/dev/null 2>&1; then
    pkill -f "http\.server 8001" 2>/dev/null
    echo "Stopped frontend (matched by process name)"
    stopped=1
fi

# Last resort: kill whatever still holds ports 8001/8002. A stale server from a
# previous session with an unexpected command line (or pid) would otherwise hold
# the port forever and make the next start fail with "Address already in use".
for port in 8001 8002; do
    pids="$(ss -ltnp 2>/dev/null | awk -v p=":${port}" '$4 ~ p {print $NF}' | grep -o 'pid=[0-9]*' | cut -d= -f2 | sort -u)"
    for pid in $pids; do
        kill "$pid" 2>/dev/null && {
            echo "Stopped process $pid holding port $port"
            stopped=1
        }
    done
done

if [ "$stopped" -eq 0 ]; then
    echo "Nothing to stop — system was not running."
fi

# ---------- Cleanup of orphaned MySQL sessions ----------
# A backend that crashed or abandoned a DB connection leaves its MySQL
# sessions (and their table locks) alive forever. Clean them up now that
# both servers are stopped, so the next start always begins with a fresh,
# lock-free database. The script is strictly check-then-kill for the app's
# own idle sessions -- MySQL itself is never touched, and DB being down is
# treated as a warning rather than a stop failure.
echo "Cleaning up orphaned MySQL sessions ..."
"$PYTHON" "$ROOT/kill_sql_threads.py"
