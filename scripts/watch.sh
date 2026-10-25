#!/usr/bin/env bash
set -uo pipefail

cd "$(dirname "$0")/.."

DIR=".verify"
mkdir -p "$DIR"
echo "idle" > "$DIR/status"
echo "Watching $DIR/request for a step name. Press Control-C to stop."

while true; do
    if [[ -f "$DIR/request" ]]; then
        step="$(tr -d '[:space:]' < "$DIR/request")"
        rm -f "$DIR/request"
        if [[ "$step" =~ ^[a-z]+$ ]]; then
            echo "running $step" > "$DIR/status"
            ./scripts/verify.sh "$step" > "$DIR/last.log" 2>&1
            code=$?
            if [[ $code -eq 0 ]]; then outcome="passed"; else outcome="failed"; fi
            echo "$outcome $step exit=$code" > "$DIR/status"
        else
            echo "rejected" > "$DIR/status"
        fi
    fi
    sleep 2
done
