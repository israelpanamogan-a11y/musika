# Musika — Usability test kit

Everything you need to run the classroom usability test and turn the results
into the table for Chapter 4. Nothing here needs code changes — it is
documents, two spreadsheets and one script.

## What is in here

| File | What it is | When you use it |
| --- | --- | --- |
| [`01-plan.md`](01-plan.md) | The test plan: objectives, method, participants, metrics, ethics, analysis | Read once, before recruiting anyone |
| [`02-tasks.md`](02-tasks.md) | The three task scripts, word for word, with success criteria | Print one per participant; read aloud during the session |
| [`03-consent-form.md`](03-consent-form.md) | Consent form and what happens to the notes | Print one per participant; sign before the session |
| [`04-note-sheet.md`](04-note-sheet.md) | The sheet you write on during the session | Print one per participant |
| [`05-sus-questionnaire.md`](05-sus-questionnaire.md) | The 10-item SUS form and how to score it | Hand to the participant at the end |
| [`../../scripts/usability_report.py`](../../scripts/usability_report.py) | Turns the two spreadsheets into the results table | Run after the last participant |

## The short version

1. **Prepare the system.** Seed the database and start the API and the web app
   (see the root `README.md`). Check `http://127.0.0.1:3000` opens.
2. **Recruit 5–10 classmates.** A mix of people who have and have not used a
   gig marketplace before. See `01-plan.md` for who to aim for.
3. **Run one session per person, about 20 minutes each.** Follow
   `02-tasks.md` exactly and fill in `04-note-sheet.md` as you go.
4. **Type the notes up** into `results/tasks.csv` and `results/sus.csv`.
   `results/example/` shows what a filled-in file looks like — **it is made-up
   data, do not submit it.**
5. **Run the report script:**

   ```bash
   python scripts/usability_report.py
   ```

   It prints the summary table and writes `docs/usability/results/summary.md`.
6. **Paste that summary** into `docs/test-report.md` §6 and
   `docs/manual-test-cases.md`.

## The demo accounts

Participants sign in with the seeded accounts — never with their own
credentials. All the data is fictional.

| Role | Email | Password |
| --- | --- | --- |
| Musician | `luna@musika.ph` | `password123` |
| Client (venue) | `sunset@bar.ph` | `password123` |
| Recruiter (label) | `star@label.ph` | `password123` |

## The one rule

**Do not help.** When a participant gets stuck, note it and move on. The point
is to find out where the interface is unclear, not to get them through the
task. The "Assistance given" column on the note sheet exists for this — an
assisted task counts as **not completed** for the completion rate.

## Honest reporting

If a task fails for most participants, write that down. A usability test that
reports 100 % success is not credible, and a failed task is a finding, not a
disaster — it tells you what to fix next.
