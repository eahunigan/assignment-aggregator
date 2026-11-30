#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
ASSIGNMENTS_FILE=${ASSIGNMENTS_FILE:-"$ROOT/data/assignments.json"}

fail() {
    printf 'Error: %s\n' "$*" >&2
    exit 1
}

usage() {
    cat <<'HELP'
Usage:
  ./aggregator.sh add "assignment name" "class" YYYY-MM-DD
  ./aggregator.sh list ["class"]
  ./aggregator.sh complete ID
  ./aggregator.sh summary
  ./aggregator.sh email
  ./aggregator.sh help
HELP
}

valid_date() {
    local year month day max_day
    [[ "$1" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] || return 1
    year=$((10#${1:0:4}))
    month=$((10#${1:5:2}))
    day=$((10#${1:8:2}))
    (( year >= 1 && month >= 1 && month <= 12 && day >= 1 )) || return 1
    case "$month" in
        4|6|9|11) max_day=30 ;;
        2)
            max_day=28
            if (( year % 400 == 0 || (year % 4 == 0 && year % 100 != 0) )); then
                max_day=29
            fi
            ;;
        *) max_day=31 ;;
    esac
    (( day <= max_day ))
}

open_data() {
    command -v jq >/dev/null || fail 'Install jq first (see README).'
    mkdir -p -- "$(dirname -- "$ASSIGNMENTS_FILE")"
    if [[ ! -e "$ASSIGNMENTS_FILE" ]]; then
        printf '[]\n' > "$ASSIGNMENTS_FILE"
    fi
    jq -e 'type == "array" and all(.[];
        (.id | type == "number" and . > 0 and . == floor) and
        (.name | type == "string") and (.class | type == "string") and
        (.due | type == "string") and (.complete | type == "boolean"))
        and ([.[].id] | length == (unique | length))' \
        "$ASSIGNMENTS_FILE" >/dev/null 2>&1 || fail 'Invalid assignment data. File left unchanged.'
}

save_data() {
    # Replace only after jq finishes, so a failed update keeps the old file
    local updated
    updated=$(mktemp "${ASSIGNMENTS_FILE}.XXXXXX")
    if jq "$@" "$ASSIGNMENTS_FILE" > "$updated" && mv -- "$updated" "$ASSIGNMENTS_FILE"; then
        return 0
    fi
    rm -f -- "$updated"
    fail 'Could not save assignments.'
}

add_assignment() {
    [[ $# -eq 3 ]] || fail 'Use: add "assignment name" "class" YYYY-MM-DD'
    [[ "$1" =~ [^[:space:]] && "$2" =~ [^[:space:]] ]] || fail 'Name and class cannot be blank.'
    [[ "$1$2" != *$'\n'* && "$1$2" != *$'\r'* && "$1$2" != *$'\t'* ]] || fail 'Use one line for the name and class.'
    valid_date "$3" || fail 'Use a real date in YYYY-MM-DD format.'
    open_data
    local next_id
    next_id=$(jq '([.[].id] | max // 0) + 1' "$ASSIGNMENTS_FILE")
    save_data --argjson id "$next_id" --arg name "$1" --arg class "$2" --arg due "$3" \
        '. + [{id: $id, name: $name, class: $class, due: $due, complete: false}]'
    printf 'Added assignment %s: %s\n' "$next_id" "$1"
}

list_assignments() {
    [[ $# -le 1 ]] || fail 'Use: list ["class"]'
    if [[ $# -eq 1 && ! "$1" =~ [^[:space:]] ]]; then fail 'Class cannot be blank.'; fi
    open_data
    jq -r --arg class "${1:-}" '[.[] | select(.complete == false) |
        select($class == "" or .class == $class)] | sort_by(.due, .id) |
        if length == 0 then "No unfinished assignments"
        else "ID | Due | Class | Assignment",
            (.[] | "\(.id) | \(.due) | \(.class) | \(.name)") end' "$ASSIGNMENTS_FILE"
}

complete_assignment() {
    [[ $# -eq 1 && "$1" =~ ^[1-9][0-9]*$ ]] || fail 'Use: complete ID (a positive number)'
    open_data
    jq -e --arg id "$1" 'any(.[]; (.id | tostring) == $id)' "$ASSIGNMENTS_FILE" >/dev/null || fail 'Assignment not found.'
    save_data --arg id "$1" 'map(if (.id | tostring) == $id then .complete = true else . end)'
    printf 'Assignment %s marked complete.\n' "$1"
}

summary() {
    [[ $# -eq 0 ]] || fail 'Use: summary'
    printf 'Assignment summary — %s\n\n' "$(date '+%Y-%m-%d')"
    list_assignments
}

command=${1:-help}
if (( $# > 0 )); then shift; fi
case "$command" in
    add) add_assignment "$@" ;;
    list) list_assignments "$@" ;;
    complete) complete_assignment "$@" ;;
    summary) summary "$@" ;;
    email) source "$ROOT/scripts/email.sh"; send_email "$@" ;;
    help|--help|-h) usage ;;
    *) usage >&2; fail "Unknown command: $command" ;;
esac
