#!/usr/bin/env bash
# Loaded by aggregator.sh so the email uses the same summary as the terminal
send_email() {
    [[ $# -eq 0 ]] || fail 'Use: email'
    command -v curl >/dev/null || fail 'Install curl first.'
    local config
    config=${EMAIL_CONFIG:-"$HOME/.config/assignment-aggregator/email.conf"}
    [[ -f "$config" ]] || fail "Email setup missing: $config (see README)."
    # This is your own shell configuration, kept outside the repository
    source "$config"
    [[ -n "${SMTP_URL:-}" && -n "${SMTP_USER:-}" && -n "${SMTP_PASSWORD:-}" && -n "${EMAIL_FROM:-}" && -n "${EMAIL_TO:-}" ]] || fail 'Email configuration is incomplete.'
    [[ "$SMTP_URL" == smtp://* || "$SMTP_URL" == smtps://* ]] || fail 'SMTP_URL must start with smtp:// or smtps://.'
    [[ "$EMAIL_FROM" == *@* && "$EMAIL_TO" == *@* ]] || fail 'Enter valid sender and recipient addresses.'
    local value
    for value in "$SMTP_URL" "$SMTP_USER" "$SMTP_PASSWORD" "$EMAIL_FROM" "$EMAIL_TO"; do
        [[ "$value" != *$'\n'* && "$value" != *$'\r'* ]] || fail 'Email settings must each fit on one line.'
    done
    local message credentials auth
    message=$(mktemp)
    credentials=$(mktemp)
    trap 'rm -f -- "$message" "$credentials"' EXIT
    {
        printf 'From: %s\r\nTo: %s\r\n' "$EMAIL_FROM" "$EMAIL_TO"
        printf 'Subject: Assignment summary\r\n'
        printf 'MIME-Version: 1.0\r\nContent-Type: text/plain; charset=UTF-8\r\n\r\n'
        summary
    } > "$message"
    # A private curl config keeps the password out of command-line arguments
    auth="$SMTP_USER:$SMTP_PASSWORD"
    auth=${auth//\\/\\\\}
    auth=${auth//\"/\\\"}
    printf 'user = "%s"\n' "$auth" > "$credentials"
    if curl --silent --show-error --fail --ssl-reqd \
        --connect-timeout 10 --max-time 60 --config "$credentials" \
        --url "$SMTP_URL" --mail-from "$EMAIL_FROM" --mail-rcpt "$EMAIL_TO" \
        --upload-file "$message"; then
        printf 'Email accepted by the provider at %s.\n' "$(date '+%Y-%m-%d %H:%M')"
    else
        fail 'Email could not be sent. Check the connection and SMTP settings.'
    fi
    rm -f -- "$message" "$credentials"
    trap - EXIT
}
