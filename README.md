# Assignment Aggregator

A Bash tool that keeps assignments in one place and emails a plain-text reminder.

## The Problem

Most, if not all my classes host their assignments in different places (BrightSpace, word-of-mouth, TopHat, etc). This was a major problem for me, especially at the beginning of the year, since I was new to all of these platforms. It's risky because they all live in different places, so there's a chance I might miss an assignment.

## How It Works

Assignments are entered manually with a name, class, and due date. The script saves them in a local JSON file, lists unfinished work by deadline, and marks assignments complete using their IDs. You can also filter the list by class.

The `summary` command prints the same list used by the email command. After setting up an SMTP account and installing the cron entry, the computer can send it at midnight and 6 PM. Each email is a snapshot of unfinished work, not a list of changes since the last email.

![System diagram](docs/system-diagram.png)

[Editable diagram](docs/system-diagram.drawio)

## Tech Stack

- bash - commands, logic
- jq (JSON) - read/update completion status, sort and filter assignments
- curl - send plain-text summary via email provider
- terminal, git, GitHub
- cron - email scheduling
- data storage - `data/assignments.json`
- data source - assignments entered manually from course platforms and class announcements

No school logins, website scraping, or database setup are needed.

## Setup

Use macOS, Linux, or Windows with WSL. The script uses Bash, jq, curl, and standard terminal tools. Email scheduling also needs a running cron service.

1. Install the tools. On macOS with Homebrew:

   ```bash
   brew install jq
   ```

   Git, Bash, and curl must also be available. On Ubuntu or WSL:

   ```bash
   sudo apt update
   sudo apt install git bash jq curl cron
   ```

2. Clone the repo and open it:

   ```bash
   git clone https://github.com/eahunigan/assignment-aggregator.git
   cd assignment-aggregator
   ./aggregator.sh help
   ```

3. Add some assignments:

   ```bash
   ./aggregator.sh add "Homework 4" "CS 193" 2026-12-04
   ./aggregator.sh add "Reading notes" "SCLA 101" 2026-12-02
   ./aggregator.sh list
   ```

   On a new data file, the output is:

   ```text
   Added assignment 1: Homework 4
   Added assignment 2: Reading notes
   ID | Due | Class | Assignment
   2 | 2026-12-02 | SCLA 101 | Reading notes
   1 | 2026-12-04 | CS 193 | Homework 4
   ```

4. Try the other commands:

   ```bash
   ./aggregator.sh list "CS 193"
   ./aggregator.sh complete 1
   ./aggregator.sh summary
   ```

   Class names must match exactly, including capitalization. Completed assignments stay in the file but disappear from unfinished lists. A list with no matches prints `No unfinished assignments`.

Dates use `YYYY-MM-DD`. Invalid dates, blank names/classes, and unknown IDs produce an error without changing existing records. Past dates are allowed so overdue assignments stay visible. The first data command creates an empty data file if one does not exist. Running from another folder also works because the default data path is based on the script's location.

### Try the sample without changing your assignments

```bash
ASSIGNMENTS_FILE="$PWD/data/sample-assignments.json" ./aggregator.sh list
```

Use the sample with read-only commands. For a separate editable practice file:

```bash
cp data/sample-assignments.json /tmp/assignment-demo.json
export ASSIGNMENTS_FILE=/tmp/assignment-demo.json
./aggregator.sh list
./aggregator.sh complete 1
unset ASSIGNMENTS_FILE
```

## Email Setup

The core tracker works without email credentials. Real email delivery requires your provider's SMTP server and an SMTP/app password or another supported username/password credential. Accounts that require OAuth-only SMTP will need a different provider or a future OAuth integration.

1. Create a private configuration file outside the repo:

   ```bash
   mkdir -p "$HOME/.config/assignment-aggregator"
   cp email.conf.example "$HOME/.config/assignment-aggregator/email.conf"
   chmod 600 "$HOME/.config/assignment-aggregator/email.conf"
   nano "$HOME/.config/assignment-aggregator/email.conf"
   ```

2. Replace all example values with your SMTP URL, username, app password, sender, and recipient. The example uses Gmail's SMTP server. Use your provider's settings; don't use an ordinary account password if an app password is required. This file is sourced as shell configuration, so only use your own trusted file.

3. Preview and send:

   ```bash
   ./aggregator.sh summary
   ./aggregator.sh email
   ```

   Check the recipient's inbox and spam folder. A success message means the SMTP provider accepted the message; it does not prove inbox delivery. A missing config, network failure, or authentication error prints an error and exits unsuccessfully. TLS is required and connection timeouts keep the command from hanging indefinitely.

Never commit passwords. The real configuration and assignment data are excluded from Git. Tests use a local stand-in for curl and never send a real email.

## Schedule the Emails

After a real test email works, run:

```bash
bash scripts/install-cron.sh
crontab -l
```

The installer adds one entry beginning with `0 0,18 * * *`, which runs at midnight and 6 PM in the computer's local time zone. It preserves other jobs and replaces its own entry if run again. It uses the default data and email configuration locations. Run it again if you move the repo.

The computer must be awake, connected to the internet, and running cron. On Linux/WSL, you may need `sudo service cron start`; WSL must remain running. On macOS, system privacy permissions may prevent cron from reading a repo inside Documents; use an accessible folder such as `~/Projects/assignment-aggregator` if the log reports permission errors. This script does not change those permissions for you.

Check `email.log` in the repo for results. To stop reminders, run `crontab -e` and remove the line ending with `# assignment-aggregator`.

## Tests

```bash
bash tests/workflow.sh
```

The tests use temporary files. They check date validation, sorting, completion, empty lists, class filtering, damaged JSON, email output/failure handling, and cron installation without replacing your real crontab. No extra testing libraries are required.

Current validation: the local workflow tests and fresh-clone setup pass. Real curl also delivered a summary through a certificate-verified local TLS SMTP test server. Gmail SMTP delivery and a real cron-triggered test email were verified on November 30, 2026. The daily midnight/6 PM schedule is installed; the test used a temporary earlier run time rather than waiting for a daily slot. The schedule is not installed automatically when you clone or run the tracker.

## Roadmap

- [x] Set up GitHub repo, README
- [x] Write a sample JSON
- [x] Add a command for saving new assignments, checks for correctly formatted dates
- [x] Add a command for listing unfinished assignments in due-date order
- [x] Add a command that marks assignments complete using its ID
- [x] Generate plain-text summary of unfinished assignments
- [x] Add SMTP delivery and a cron installer
- [x] Test the local workflow and error handling
- [x] Filter assignments by class — Schedule feature, built on `feature/filter-by-class`
- [x] Verify Gmail delivery and a real cron-triggered test; install the midnight/6 PM schedule
- [ ] Edit assignment details after adding them
- [ ] Highlight assignments due within 24 hours

## Limitations

Run one command that changes assignments at a time. Updates use a temporary file to avoid replacing the data after a failed jq command, but there is no locking for simultaneous writers. Due dates are calendar dates, not specific times. The app does not retry failed emails or catch up on reminders missed while the computer was asleep.

## Demo

[Recording checklist](docs/recording-checklist.md)

## Planning Documents

- [Design document](docs/design-doc.md)
- [MVP Planning PDF](docs/MVP%20Planning.pdf)
- [Eisenhower Matrix](docs/eisenhower-matrix.md)

## Files

- `aggregator.sh` - assignment commands and text summary
- `scripts/email.sh` - SMTP delivery
- `scripts/install-cron.sh` - reminder schedule
- `data/sample-assignments.json` - example records
- `tests/workflow.sh` - temporary-data workflow checks
- `docs/` - planning, diagram, and recording notes
