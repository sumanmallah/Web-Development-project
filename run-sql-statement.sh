#!/usr/bin/env bash

set -euo pipefail

usage() {
  cat <<'EOF'
Usage: run-sql-statement.sh [options] [SQL...]

Run an ad-hoc SQL statement against an SQLite database.

Options:
  -d, --database PATH   Path to the SQLite database file (default: ./database.sqlite)
  -s, --statement SQL   SQL string to execute
  -f, --file FILE       Read SQL to execute from FILE
  -h, --help            Show this help text and exit

If no SQL is provided via options or positional arguments and stdin is not a TTY,
the script reads the SQL statement from stdin.
EOF
}

ensure_sqlite() {
  if ! command -v sqlite3 >/dev/null 2>&1; then
    echo "Error: sqlite3 command not found in PATH." >&2
    echo "Install SQLite (https://sqlite.org) and try again." >&2
    exit 127
  fi
}

DATABASE="${DB_FILE:-./database.sqlite}"
SQL_STRING=""
SQL_FILE=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    -d|--database)
      if [[ $# -lt 2 ]]; then
        echo "Error: --database requires a path argument." >&2
        exit 1
      fi
      DATABASE="$2"
      shift 2
      ;;
    -s|--statement)
      if [[ -n "$SQL_FILE" ]]; then
        echo "Error: cannot mix --statement and --file." >&2
        exit 1
      fi
      if [[ $# -lt 2 ]]; then
        echo "Error: --statement requires an argument." >&2
        exit 1
      fi
      SQL_STRING="$2"
      shift 2
      ;;
    -f|--file)
      if [[ -n "$SQL_STRING" ]]; then
        echo "Error: cannot mix --statement and --file." >&2
        exit 1
      fi
      if [[ $# -lt 2 ]]; then
        echo "Error: --file requires a path argument." >&2
        exit 1
      fi
      SQL_FILE="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    --)
      shift
      break
      ;;
    -*)
      echo "Unknown option: $1" >&2
      usage
      exit 1
      ;;
    *)
      # Treat the first non-flag argument as SQL if nothing else provided.
      if [[ -z "$SQL_STRING" && -z "$SQL_FILE" ]]; then
        SQL_STRING="$1"
      else
        SQL_STRING="$SQL_STRING $1"
      fi
      shift
      ;;
  esac
done

# Append any remaining positional arguments to the SQL string.
if [[ $# -gt 0 ]]; then
  SQL_STRING="${SQL_STRING:+$SQL_STRING }$*"
fi

if [[ -n "$SQL_FILE" ]]; then
  if [[ ! -f "$SQL_FILE" ]]; then
    echo "Error: SQL file '$SQL_FILE' not found." >&2
    exit 1
  fi
  SQL_INPUT="$(cat "$SQL_FILE")"
elif [[ -n "$SQL_STRING" ]]; then
  SQL_INPUT="$SQL_STRING"
elif ! [[ -t 0 ]]; then
  SQL_INPUT="$(cat -)"
else
  echo "Error: no SQL statement provided." >&2
  usage
  exit 1
fi

ensure_sqlite

sqlite3 "$DATABASE" <<SQL_INPUT
$SQL_INPUT
SQL_INPUT
