# Musika — Participant task scripts

Print this. Read the **SAY** lines word for word. Everything in italics is
for you, not for the participant.

Before the first task, read the whole intro out loud:

> *"Thanks for coming. I'm testing the Musika website — the site that connects
> Filipino musicians with gigs. I'm not testing you, and I'm not testing my
> code. I'm testing the design, so that I can fix the parts that are confusing.
> If something doesn't make sense, that's useful to me — I want to hear it.*
>
> *Please think out loud as you go. Say whatever is going through your head,
> even if it feels obvious or silly. Especially the parts where you're not
> sure what to do.*
>
> *Nothing here is real. These are demo accounts with made-up gigs, and I'll
> ask you to stop at any point. Ready?"*

**Then stop talking.** The participant drives from here.

---

## The rule about help

| Situation | What you do |
| --- | --- |
| They ask "where do I…?" | *"There's no wrong way round — have a go and see what happens."* |
| They are stuck for over a minute | Note the screen they are on and the time, then say *"Let's try the next one."* Count it as **not completed**. |
| They click something that errors | Let the error appear. Note it. Say nothing. |
| They ask "am I doing this right?" | *"Whatever you think is right — go with your instinct."* |
| They ask about something not in a task | Answer briefly and move on; note it under "issues". |

Never point at a control, never name a button, never say "that's the Apply
button". If you do, that task is **assisted**.

---

## The state you need before the session

Seed the database and start the system (`python -m app.seed`, then the API and
the web app — see the root `README.md`). The app uses path URLs, so you can
open the screen a task starts from directly:

| Screen | Address |
| --- | --- |
| Gig board | http://127.0.0.1:3000/gigs |
| Musician directory | http://127.0.0.1:3000/musicians |
| Dashboard | http://127.0.0.1:3000/dashboard |

Log in as the musician once and leave the browser there, so the participant's
first screen is the gig board rather than a login form.

Confirm these exist before you start:

- [ ] At least three open gigs on the gig board
- [ ] The musician account has one application in **Pending**
- [ ] One gig is already **Completed**, with no review yet from either side
- [ ] The client account has one gig with a pending applicant

---

# Task 1 — Post a gig

**Role:** client · **Start point:** logged in as the client (`sunset@bar.ph`)

> **SAY:** *"You're a venue manager. A musician has just asked whether you
> could use a solo acoustic set on Friday night. Please post that gig so
> other musicians can apply to it."*

**Details you may add if they ask what to include** (only if they ask):

- The gig is a solo acoustic set, Friday night.
- The budget is ₱3,000.
- The location is Makati.

Do not suggest fields, buttons or wording.

**Success criteria — all three, and nothing else counts:**

1. A gig exists with a title mentioning acoustic.
2. Its status is **open** and it appears on the public gig board.
3. The participant reached the success screen without you pointing at anything.

**Record:** completion (yes/no), time, the route they took, and anything they
said about the form.

---

# Task 2 — Apply for a gig, then accept an applicant

This task has two halves and needs two logins. Do the switch yourself.

## 2a — The musician applies

**Role:** musician · **Start point:** logged in as the musician (`luna@musika.ph`)

> **SAY:** *"You've seen a gig on the board that you'd like to play. Please
> apply for it. Write a short message to the venue to say why you're a good
> fit."*

**Success criteria:**

1. An application exists for that gig with status **pending**.
2. It appears under the musician's own applications.
3. No help was given.

## 2b — The client accepts an applicant

**Switch the browser to the client account yourself.** Do not narrate the
switch beyond: *"Now I'd like you to look at this from the venue's side."*

> **SAY:** *"You've got an application for one of your gigs. Please choose
> one musician and accept them for the gig."*

**Success criteria:**

1. The gig's status is **booked**.
2. The chosen application is **accepted** and any other applications on that
   gig are **rejected**.
3. The participant found the applicant list without being pointed to it.

**Record:** completion of each half separately, plus time for each.

**Watch for:** the applicant list lives on the gig's own page, not on the
dashboard. If the participant goes to the dashboard first and cannot find it,
that is a finding — note it.

---

# Task 3 — Leave a review after a completed gig

**Start point:** on a gig that is already **completed** (the venue finished
the gig), as one of the two sides.

> **SAY:** *"That gig happened last week and went well. Please leave a review
> for the person you worked with — you can give them a rating out of five and
> say how it went."*

Do the musician's side first, then the client's side.

**Success criteria:**

1. A review exists with a rating between 1 and 5.
2. It appears on the other person's profile, and the average rating updates.
3. The participant found the review option without being pointed at it.

**Watch for:** the review option only appears on a **completed** gig. If the
participant is looking at an open or booked gig, that is a finding — write
down which gig they were on and what they said.

**Record:** completion for each side, time, and where they looked first.

---

# After the last task

> **SAY:** *"That's all three. One last thing — here's a short questionnaire
> about how the system felt to use. There are no right answers, and the odd
> questions are backwards on purpose. Can you fill it in?"*

Hand them [`05-sus-questionnaire.md`](05-sus-questionnaire.md).

> **SAY:** *"Finally — is there anything about the site you found confusing,
> or that you'd change? Anything at all."*

Write the answer down **verbatim** on the note sheet. This is where the best
quotes for your report come from.

Then thank them, and remind them their sheets are anonymous.

---

# Quick reference — the note sheet columns

Fill these in on [`04-note-sheet.md`](04-note-sheet.md) as you go:

| Column | What to write |
| --- | --- |
| Start time / end time | Wall-clock times |
| Completed? | Y / N (N if assisted) |
| Time taken | Minutes and seconds |
| Route taken | Which screens, in order |
| Errors | What they clicked that did not work |
| Assistance | What you had to do — and then the task counts as **not** completed |
| Where they got stuck | The screen and the moment |
| Quotes | Their exact words, in quotation marks |

---

# If a task cannot be run

Sometimes the data is not in the state a task needs (a gig was already
reviewed, an application was withdrawn). Reset before the next participant:

```bash
cd backend
.venv\Scripts\python.exe -m app.seed
```

That puts the demo data back. Do it **between** participants, never during
one.
