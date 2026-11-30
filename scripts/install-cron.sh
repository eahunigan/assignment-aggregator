#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
command -v crontab >/dev/null || { echo 'Error: crontab is not installed.' >&2; exit 1; }
[[ -f "${EMAIL_CONFIG:-$HOME/.config/assignment-aggregator/email.conf}" ]] || {
    echo 'Error: Set up and test email before installing the schedule.' >&2
    exit 1
}
# Cron treats percent signs specially; keep the checkout path simple
case "$ROOT" in
    *"'"*|*"%"*|*$'\n'*) echo 'Error: Use a folder path without apostrophes, percent signs, or newlines.' >&2; exit 1 ;;
esac
[[ -z "${EMAIL_CONFIG:-}${ASSIGNMENTS_FILE:-}" ]] || {
    echo 'Error: Install the schedule with the default email and data locations.' >&2
    exit 1
}
old=$(mktemp)
new=$(mktemp)
trap 'rm -f "$old" "$new"' EXIT
if ! crontab -l > "$old" 2> "$new"; then
    if ! grep -qi 'no crontab' "$new"; then
        cat "$new" >&2
        exit 1
    fi
fi
# Keep other scheduled jobs and replace only this project's marked entry
sed '/# assignment-aggregator$/d' "$old" > "$new"
printf "0 0,18 * * * PATH=/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin /bin/bash '%s/aggregator.sh' email >> '%s/email.log' 2>&1 # assignment-aggregator\n" "$ROOT" "$ROOT" >> "$new"
crontab "$new"
printf 'Reminders scheduled for midnight and 6 PM in the computer’s local time zone.\n'
