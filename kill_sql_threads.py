"""
Cleanup for orphaned MySQL sessions left by the backend.

Every APPLICANTS query in the backend acquires a pooled connection and is
supposed to return it with connection.close().  When a statement raises (or
the pool is exhausted), a connection can be abandoned mid-transaction.  The
abandoned socket keeps its row/table locks and its pool slot alive even after
stop_system.sh kills the backend process, which makes the NEXT run of the
system fail with lock wait timeouts (1205) or pool exhaustion until somebody
kills the stale threads by hand.

Run this script after stopping the backend (stop_system.sh calls it for you)
and it closes exactly those leftover sessions:

  * verified against MySQL's live process list, not guessed
  * only threads belonging to the application's DB user are considered
  * only idle ("Sleep") threads are killed -- never one mid-query
  * the connection issuing the KILLs excludes itself, so it can't kill
    its own session
  * MySQL as a server is never touched: root/system threads are invisible
    to an unprivileged user anyway and are filtered out as well
  * any MySQL error (server down, permissions, etc.) is reported as a
    warning and never blocks the system shutdown

Run:  YOUR_PYTHON_VENV_PATH/python kill_sql_threads.py
"""

import sys

from mysql.connector import connect, Error

# Credentials are the datasource the backend already owns (read-only usage:
# SHOW PROCESSLIST / KILL belong to the same application user's sessions).
DB_USER = "YOUR_USER_NAME"
DB_PASSWORD = "YOUR_USER_PASSWORD"
DB_HOST = "localhost"
DB_DATABASE = "YOUR_DATABASE_NAME"

# An idle session younger than this is possibly a live pool connection that
# just finished a query -- only orphaned-looking sessions age past it.
IGNORE_IDLE_UNDER_SECONDS = 5


def fetch_idle_sessions():
    """Return [(thread_id, time_s)] for idle sessions of the app's DB user."""
    connection = connect(
        user = DB_USER,
        password = DB_PASSWORD,
        host = DB_HOST,
        database = DB_DATABASE,
    )
    try:
        cursor = connection.cursor()
        cursor.execute("show processlist")
        own_id = connection.connection_id

        victims = []
        for (
            thread_id,
            session_user,
            _host,
            _db,
            command,
            time_s,
            _state,
            _info,
        ) in cursor.fetchall():
            if session_user != DB_USER:
                continue          # someone else's session: never touched
            if thread_id == own_id:
                continue          # this cleanup session: never kills itself
            if command != "Sleep":
                continue          # actively working: never unsafe-killed
            if time_s < IGNORE_IDLE_UNDER_SECONDS:
                continue          # too young: assume a live in-flight query
            victims.append((thread_id, time_s))

        return victims
    finally:
        connection.close()


def kill_sessions(thread_ids):
    """Send one dedicated KILL per id using fresh short-lived sessions."""
    for thread_id in thread_ids:
        try:
            connection = connect(
                user = DB_USER,
                password = DB_PASSWORD,
                host = DB_HOST,
                database = DB_DATABASE,
            )
            try:
                cursor = connection.cursor()
                cursor.execute(f"kill {int(thread_id)}")
            finally:
                connection.close()
            print(f"Killed orphaned MySQL session {thread_id}")
        except Error as err:
            # The session may have exited by itself since listing; that is
            # not a failure of the cleanup.
            print(f"Could not kill session {thread_id}: {err}", file = sys.stderr)


def main():
    try:
        victims = fetch_idle_sessions()
    except Error as err:
        print(f"MySQL not reachable, skipping orphan cleanup: {err}", file = sys.stderr)
        return 0    # never block the system shutdown behind this
    except Exception as err:
        print(f"Unexpected error during orphan cleanup: {err}", file = sys.stderr)
        return 0

    if not victims:
        print("No orphaned MySQL sessions found.")
        return 0

    print(f"Found {len(victims)} orphaned MySQL session(s); killing them.")
    kill_sessions([thread_id for thread_id, _time in victims])
    return 0


if __name__ == "__main__":
    sys.exit(main())
