# Recording checklist

Aim for about 3 minutes 30 seconds. Use these as prompts, not a script to read.

## Before recording

- Run `bash tests/workflow.sh`.
- Practice explaining the code in your own words.
- Use a separate demo data file so your real assignments stay unchanged.
- Keep passwords and email configuration off screen.
- If showing email, test it with your own inbox first. Local tests alone do not show inbox delivery.

## 0:00–0:30 — Problem

- Assignments spread across Brightspace, TopHat, and class announcements
- Easy to miss something when checking several places
- One list of unfinished work, sorted by deadline

## 0:30–1:40 — Live demo

From the repo folder, start with a new demo file:

```bash
export ASSIGNMENTS_FILE="$(mktemp)"
printf '[]\n' > "$ASSIGNMENTS_FILE"
./aggregator.sh add "Homework 4" "CS 193" 2026-12-04
./aggregator.sh add "Reading notes" "SCLA 101" 2026-12-02
./aggregator.sh list
./aggregator.sh list "CS 193"
./aggregator.sh complete 1
./aggregator.sh summary
./aggregator.sh add "Bad date" "CS 193" 2026-02-30
```

Show that the earlier deadline comes first, filtering works, completed work disappears, and an impossible date is rejected. If email is configured, run `./aggregator.sh email` and show the received message. Otherwise explain the missing email verification honestly.

Finish the demo with `unset ASSIGNMENTS_FILE` so later commands use your normal file again.

## 1:40–3:00 — Code walkthrough

Pick two parts you can explain without reading every line:

- `valid_date`: how the script checks the format, days in each month, and leap years
- `list_assignments`: how jq removes completed records, optionally matches a class, then sorts by date and ID
- `save_data`: why the output goes to a temporary file before replacing the old data

Things to understand before recording:

- Why quoted names/classes can contain spaces
- Why `--arg` treats input as text instead of jq code
- Why zero-padded `YYYY-MM-DD` dates sort in calendar order
- Why completed assignments stay in JSON
- Why cron needs the computer awake

Use the actual branch and commit history to show how changes were divided. Describe the real dates and work done; do not claim development happened over weeks if it did not.

## 3:00–3:30 — What's next

- Editing existing assignments
- Highlighting deadlines within 24 hours
- Remaining email/schedule verification, if not yet finished

## After recording

- Keep the video between 3 and 4 minutes
- Upload it as public or unlisted
- Open the link in an incognito window to check access
- Add the link under Demo in README and push that change
- Submit the video link and public repo link in Ed
