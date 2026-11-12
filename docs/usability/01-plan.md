# Musika — Usability test plan

## 1. Why this test exists

The automated tests in `docs/test-report.md` prove the system does the right
things. They cannot tell you whether a **person** can find the right button.

This test answers one question:

> Can a musician, a venue and a recruiter each complete the three core jobs
> of the marketplace — post or find a gig, apply or get invited, and review
> each other — **without being told where to click**?

Everything in Musika is server-enforced, so the risk this test is looking for
is not "the rule is missing" but "the rule exists and the participant never
found the screen that enforces it".

## 2. Objectives

| # | Objective | How it is measured |
| --- | --- | --- |
| O1 | A participant can post a gig (client) without guidance | Task 1 completion + time |
| O2 | A participant can apply for a gig and be accepted (musician, client) | Task 2 completion + time |
| O3 | A participant can leave a review after a completed gig (both sides) | Task 3 completion + time |
| O4 | The three roles can tell the screens apart | Post-session question |
| O5 | Participants find the system usable | SUS score (target ≥ 68) |

## 3. Method

**Think-aloud usability test**, one participant at a time, moderated.

- The participant does the talking; you take notes and stay quiet.
- You give a task in the words on the task sheet, then say nothing until they
  ask for help or finish.
- You never say "click the green button" or "that's the Apply button".
- If they ask "where do I…?", say: *"There's no wrong way round — have a go and
  see what happens."* If they are genuinely stuck for more than about a minute,
  note the point where they stopped and move on.
- Screen-record or note the route they took. The route is often more
  interesting than the time.

This method finds *navigation* problems (wrong screen, unclear wording,
missing back link). It does not measure performance, and it does not replace
the automated tests.

### Why moderated, one at a time?

A group session is faster but the first confident participant changes what
everybody else does. Five individual sessions of twenty minutes is a morning,
and it produces findings you can quote one by one in Chapter 4.

## 4. Participants

**Target: 5–10 classmates.** Five is the minimum that gives a usable result;
ten is comfortable. Aim for a mix:

| Group | How many | Why |
| --- | --- | --- |
| Musicians or people who play an instrument | 2–3 | The role the marketplace is built around |
| Venue / organiser types (bar owner, events person) | 1–2 | The people who post gigs |
| Recruiter / label types | 1–2 | The role that uses the invite flow |
| **Has used a gig marketplace before** (SoundCloud, Facebook groups, Jobstreet, a booking app) | at least 2 | People with a mental model are the harshest testers |
| **Has never used one** | at least 2 | These reveal where the labels are unclear |

Do **not** recruit only programmers or only people who have seen this
project. Mentioning that you built it changes how people behave.

Record for each participant: the code (`P1`, `P2`, …), their role, and
whether they have used a similar marketplace before. Use the code in every
note — no names.

## 5. Tasks

Three tasks, one per core job of the marketplace. The full scripts, with the
starting point and the success criteria for each, are in
[`02-tasks.md`](02-tasks.md).

| ID | Task | Role | Start point |
| --- | --- | --- | --- |
| T1 | Post a gig for a Friday night acoustic set | Client | Logged in as the client |
| T2 | Apply for a gig, then accept an applicant as the client | Musician, then Client | Logged in as the musician |
| T3 | Leave a review after a completed gig | Both sides | On a gig that is already completed |

Each participant does **all three**. T2 and T3 involve two accounts, so for
those you switch the browser between the musician and the client login — do
it yourself, without explaining the switch.

## 6. Metrics

| Metric | Definition | Target |
| --- | --- | --- |
| Task completion rate | Tasks completed unaided ÷ tasks attempted | ≥ 90 % |
| Time on task | Wall-clock from "you may start" to the participant saying it is done | Recorded, no target — used to compare |
| Errors | Times the participant goes somewhere they cannot get back from, or clicks something that fails | Count them; they are findings |
| Assistance | Times you had to point, click or explain | Count them; an assisted task counts as **not completed** |
| SUS score | Standard 10-item System Usability Scale | ≥ 68 |
| Qualitative findings | What nearly stopped them; what confused them | Top three listed in the summary |

**On time-on-task:** record it, but do not set a target and do not rank
participants by it. People who are new to a category are slower, and that is
a finding about the interface, not about the person.

**On errors:** an error is not the same as a mistake. An error is the
participant's own wrong turn that the interface did not prevent or explain.
Count them; do not correct them.

## 7. Ethics and data handling

This is a **classroom evaluation of an academic prototype**.

- **No real data.** Participants use the seeded demo accounts. No real gig, no
  real venue, no real payment, no real person is involved.
- **No personal data is collected.** No names, no student numbers, no email
  addresses, no photographs. Each participant gets a code (`P1`, `P2`, …) and
  the note sheet carries only that code.
- **Voluntary.** A participant can stop at any point, and their data is
  discarded without giving a reason. Say this out loud before starting.
- **No recording without permission.** If you want to screen-record, ask
  first and get a yes on the consent form. If nobody agrees, take notes.
- **Results are reported in aggregate**, with quotes that cannot identify
  anyone. A quote like *"I could not find where to leave a review"* is fine;
  a quote naming a course, a year and a school is not.
- **Keep the sheets.** They are the raw evidence behind Chapter 4. Store them
  with the rest of the project documentation.

The full wording is in [`03-consent-form.md`](03-consent-form.md).

## 8. Analysis

1. **Completion rate first.** For each task, how many participants finished
   it unaided? Any task under 100 % is a finding — look at the participants
   who failed and find what they had in common.
2. **Where they stopped.** For each failed or assisted task, find the screen
   where it stalled. That screen is what you fix.
3. **Verbatim quotes.** Pull two or three short quotes that illustrate the
   biggest problem. These go in the report verbatim.
4. **SUS.** Score each participant's sheet, then take the mean. Report the
   mean and the range, not just the mean.
5. **Write it up.** Three sections: *what worked*, *what did not work*, and
   *what I would change first*. Be specific about the screen, not vague about
   "usability".

## 9. The script that does the arithmetic

You do not have to compute anything by hand.

1. Type your notes into `results/tasks.csv` (one row per participant per task).
2. Type the questionnaires into `results/sus.csv` (one row per participant).
3. Run:

   ```bash
   python scripts/usability_report.py
   ```

   It prints the completion rates, the median time per task, the SUS scores
   and the most frequent issues, and writes `results/summary.md` — a table you
   can paste straight into the report.

## 10. What to do with the result

- Paste `results/summary.md` into `docs/test-report.md` §6, replacing
  *"To be completed by the student"*.
- Update the usability table at the bottom of
  [`../manual-test-cases.md`](../manual-test-cases.md).
- If a task failed often, fix it and re-run that one task with two or three
  people. The fix and the re-test are both worth writing about.
