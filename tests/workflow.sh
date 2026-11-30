#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export ASSIGNMENTS_FILE="$work/assignments.json"
app="$ROOT/aggregator.sh"

expect_error() {
    if "$@" > "$work/error" 2>&1; then
        printf 'FAIL: expected an error from %s\n' "$*" >&2
        exit 1
    fi
}

[[ "$("$app" list)" == 'No unfinished assignments' ]]
"$app" add 'Later homework' 'CS 193' 2026-12-04
"$app" add 'Earlier reading' 'SCLA 101' 2026-12-02
"$app" add 'Quote " and $ sign' 'CS 193' 2026-12-03
jq -e 'length == 3 and .[2].id == 3 and .[2].complete == false' "$ASSIGNMENTS_FILE" >/dev/null
[[ "$("$app" list | sed -n '2p')" == '2 | 2026-12-02 | SCLA 101 | Earlier reading' ]]
for date in 2026-02-29 2026-04-31 2026-13-01 2026-00-01 2026-01-00 0000-01-01 26-1-1; do
    expect_error "$app" add 'Invalid' 'CS' "$date"
done
expect_error "$app" add '' 'CS' 2026-12-01
expect_error "$app" add 'Name' '  ' 2026-12-01
expect_error "$app" add $'Two\nlines' 'CS' 2026-12-01
expect_error "$app" add 'Missing arguments'
expect_error "$app" nonsense
expect_error "$app" list '  '
expect_error "$app" list 'CS 193' extra
[[ "$("$app" list 'No such class')" == 'No unfinished assignments' ]]
[[ "$("$app" list 'CS 193' | wc -l | tr -d ' ')" == 3 ]]
! "$app" list 'CS 193' | grep -q 'Earlier reading'
"$app" add 'Leap day' 'CS 193' 2028-02-29
"$app" complete 1
"$app" complete 1
jq -e '.[0].complete == true and .[1].complete == false' "$ASSIGNMENTS_FILE" >/dev/null
! "$app" list | grep -q 'Later homework'
expect_error "$app" complete 99
expect_error "$app" complete '1.0'
expect_error "$app" complete
"$app" summary | grep -q 'Earlier reading'
for id in 2 3 4; do "$app" complete "$id"; done
"$app" summary | grep -q 'No unfinished assignments'
printf '{broken' > "$ASSIGNMENTS_FILE"
expect_error "$app" add 'Keep data' 'CS' 2026-12-01
[[ "$(cat "$ASSIGNMENTS_FILE")" == '{broken' ]]
printf '[{"id":1}]' > "$ASSIGNMENTS_FILE"
expect_error "$app" list
printf '[]\n' > "$ASSIGNMENTS_FILE"
expect_error env EMAIL_CONFIG="$work/missing" "$app" email

# Capture the email locally; this does not claim delivery to an inbox
mkdir "$work/bin"
export EMAIL_CONFIG="$work/email.conf"
export MAIL_CAPTURE="$work/message.txt"
cat > "$EMAIL_CONFIG" <<'CONFIG'
SMTP_URL='smtps://example.invalid:465'
SMTP_USER='test'
SMTP_PASSWORD='test-only-password'
EMAIL_FROM='sender@example.invalid'
EMAIL_TO='recipient@example.invalid'
CONFIG
cat > "$work/bin/curl" <<'CURL'
#!/usr/bin/env bash
set -euo pipefail
while (( $# > 0 )); do
    if [[ "$1" == --upload-file ]]; then cp "$2" "$MAIL_CAPTURE"; fi
    shift
done
exit "${MAIL_EXIT:-0}"
CURL
chmod +x "$work/bin/curl"
export PATH="$work/bin:$PATH"
"$app" email
 grep -q 'Subject: Assignment summary' "$MAIL_CAPTURE"
 grep -q 'No unfinished assignments' "$MAIL_CAPTURE"
expect_error env MAIL_EXIT=7 "$app" email
"$app" add 'Email homework' 'CS 193' 2026-12-01
"$app" email
grep -q 'Email homework' "$MAIL_CAPTURE"

# Test cron installation without changing the user's scheduled jobs
export HOME="$work/home"
mkdir -p "$HOME/.config/assignment-aggregator"
cp "$EMAIL_CONFIG" "$HOME/.config/assignment-aggregator/email.conf"
unset EMAIL_CONFIG ASSIGNMENTS_FILE
export CRON_CAPTURE="$work/crontab"
printf '15 9 * * * echo existing-job\n' > "$CRON_CAPTURE"
cat > "$work/bin/crontab" <<'CRON'
#!/usr/bin/env bash
if [[ "$1" == -l ]]; then cat "$CRON_CAPTURE"; else cp "$1" "$CRON_CAPTURE"; fi
CRON
chmod +x "$work/bin/crontab"
bash "$ROOT/scripts/install-cron.sh"
bash "$ROOT/scripts/install-cron.sh"
[[ "$(grep -c '# assignment-aggregator$' "$CRON_CAPTURE")" == 1 ]]
grep -q 'existing-job' "$CRON_CAPTURE"
grep -q '^0 0,18 ' "$CRON_CAPTURE"
printf 'PASS: assignments, validation, summary, email handling, and cron setup\n'
