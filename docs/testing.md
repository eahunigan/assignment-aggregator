# Validation notes

Checked on November 30, 2026, on macOS.

## Passed

- Fresh clone: help, add, list, class filter, complete, and summary using the README commands
- `bash tests/workflow.sh`: normal inputs, impossible dates, blanks, missing arguments, unknown commands and IDs, empty lists, damaged JSON, and class filtering
- Email output capture: expected headers, unfinished assignments only, and a clear error when the mail command fails
- Cron stand-in: midnight/6 PM expression, existing jobs preserved, no duplicate project entry after reinstalling
- Real curl integration: delivery to a local TLS SMTP test server with certificate verification enabled; captured summary had the correct due-date order and excluded completed work
- Bash syntax and Git whitespace checks

The TLS integration used temporary test credentials and a local test certificate. It did not contact an external provider or deliver to an inbox.

## Still needs a configured account

- A real message accepted by the chosen SMTP provider and received in the intended inbox
- Installing the schedule and verifying an actual midnight or 6 PM run

## Build history

The planning commits predate implementation. Implementation and the class-filter feature were added on November 30. The feature was tested along with the original workflow on a separate feature branch, then merged into main. That branch is now named `feature/filter-by-class`. This history does not demonstrate implementation spread over the assignment's multiweek window.
