#!/bin/bash
set -e

FROM_PATH="$1"
TO_PATH="$2"
OUTPUT_FILE="$3"

D2D_OPTIONS=""
SPIN_DB=false
DB_PORT=5432

if [ -z "$FROM_PATH" ] || [ -z "$TO_PATH" ] || [ -z "$OUTPUT_FILE" ]; then
  echo "Missing required arguments!"
  echo "Usage: $0 <from-path> <to-path> <output-file> [--options \"<options>\"] [--spin-db] [--port <db-port>]"
  exit 1
fi

shift 3
while [[ "$#" -gt 0 ]]; do
  case "$1" in
    --options)
      [[ $# -ge 2 ]] || { echo "Error: --options requires a value"; exit 1; }
      D2D_OPTIONS="$2"
      shift 2
      ;;
    --spin-db)
      SPIN_DB=true
      shift 1
      ;;
    --port)
      [[ $# -ge 2 ]] || { echo "Error: --port requires a value"; exit 1; }
      DB_PORT="$2"
      shift 2
      ;;
    *)
      echo "Unknown parameter: $1"
      exit 1
      ;;
  esac
done

if [ -z "$DB_PORT" ]; then
  DB_PORT=5432
fi

export DB_PORT

echo "Arguments:"
echo "FROM_PATH: $FROM_PATH"
echo "TO_PATH: $TO_PATH"
echo "D2D_OPTIONS: $D2D_OPTIONS"
echo "OUTPUT_FILE: $OUTPUT_FILE"
echo "SPIN_DB: $SPIN_DB"
echo "DB_PORT: $DB_PORT"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
COMPOSE_FILE="$SCRIPT_DIR/docker-compose.yml"
DB_STARTED=false
WORKDIR=""

cleanup() {
  if [ -n "$WORKDIR" ] && [ -d "$WORKDIR" ]; then
    rm -rf "$WORKDIR"
    echo "Temporary directory cleaned up"
  fi
  if [ "$DB_STARTED" = true ]; then
    echo "Stopping DB container..."
    if docker compose -f "$COMPOSE_FILE" --profile db down; then
      echo "DB container removed"
    else
      echo "Warning: failed to stop DB container" >&2
    fi
  fi
}
trap cleanup EXIT

if [ "$SPIN_DB" = true ]; then
  echo "Starting Postgres container on port $DB_PORT..."
  # Mark started before `up --wait` so cleanup runs even if the healthcheck times out
  DB_STARTED=true
  docker compose -f "$COMPOSE_FILE" --profile db up -d --wait db
  echo "DB container started"
fi

WORKDIR="$(mktemp -d)"
chmod 755 "$WORKDIR"

# Separate subfolders avoid overwriting if both files share the same basename
mkdir -p "$WORKDIR/from" "$WORKDIR/to"
cp "$FROM_PATH" "$WORKDIR/from/"
cp "$TO_PATH" "$WORKDIR/to/"

FROM_FILENAME=$(basename "$FROM_PATH")
TO_FILENAME=$(basename "$TO_PATH")

echo "Running ScanCode.io mapping..."

WORKDIR_HOST="$WORKDIR" docker compose -f "$COMPOSE_FILE" run --rm -T \
  scancodeio \
  run map_deploy_to_develop:"$D2D_OPTIONS" \
  "/code/from/${FROM_FILENAME}:from,/code/to/${TO_FILENAME}:to" \
  > "$OUTPUT_FILE"

echo "Output saved to $OUTPUT_FILE"
echo "Done!"
