# Musika — User manual

A short guide for each role. Every account below is seeded demo data; the
password for all of them is `password123`.

> Screenshots live in `docs/screenshots/` and the visual baselines in
> `frontend/tool/preview/`.

---

## 1. Starting the system

Two windows:

```powershell
run_backend.cmd     # API on http://127.0.0.1:8001
run_frontend.cmd    # Web on http://127.0.0.1:3000 (opens Chrome)
```

Then open **http://127.0.0.1:3000** and log in.

---

## 2. Common: signing up and logging in

**Sign up** — click *Sign up* in the top right. Pick a role:

| Role | The screen then asks you to |
| --- | --- |
| Musician | Fill in your profile: genres, bio, rate, availability, demo link |
| Client / Venue | Post gigs and manage applicants |
| Recruiter / Label | Browse musicians and send invites |

You are logged in automatically after signing up.

**Log in** — click *Log in*. Enter your email and password.

**Log out** — click *Log out* in the top bar. This invalidates every active
session for the account, not just the current browser.

**Forgot your password** — on the login screen, click *Forgot your password?*,
enter your email, and a reset link is sent. In a local demo the link is
printed in the API terminal window (email delivery is not configured). The
link opens **/reset-password**, where you set a new password. Resetting a
password also signs out all other devices.

---

## 3. Musician guide

Demo account: **luna@musika.ph** / `password123`

### 3.1 Complete your profile

*My profile* (top bar) → edit your name, location, genres (comma separated),
bio, rate from (₱), demo link, and the *Available for gigs* switch → **Save
profile**.

Your profile is what venues see in the musician directory, so a photo-ready
name, genres, rate and a demo link matter more than a long bio.

### 3.2 Find and apply to a gig

1. Click **Find gigs** (or *Gigs* in the top bar).
2. Filter by search text, genre, location, status, and sort order.
3. Click a gig to open it. You see the venue, date, location, budget and
   description.
4. Click **Apply now**, write a short message (why you, when you are
   available), optionally add a demo link → **Apply now**.

Your application appears as **pending** under *My applications*.

### 3.3 Manage your applications

*My applications* shows every application with its current status:

| Status | Meaning |
| --- | --- |
| Pending | Waiting for the client to decide |
| Accepted | You are booked |
| Rejected | The client chose another applicant |
| Withdrawn | You withdrew it yourself |

*Withdraw* is available while an application is still pending.

### 3.4 Respond to an invite

*Invites* lists invites sent to you. **Accept** or **Decline**. Only one
invite per recruiter can be pending at a time.

### 3.5 Review a client

After a gig is completed, open it and click **Leave a review**. Give 1–5 stars
and an optional comment. Your rating of the client is saved alongside the
client's rating of you.

### 3.6 Your dashboard

*Dashboard* shows pending / accepted / rejected applications, upcoming booked
gigs, waiting invites, and your average rating and review count.

---

## 4. Client (venue) guide

Demo account: **sunset@bar.ph** / `password123`

### 4.1 Post a gig

**Post gig** in the top bar → fill in:

| Field | Notes |
| --- | --- |
| Title | What the gig is (e.g. "Friday Acoustic Set") |
| Genre needed | e.g. Acoustic, Band, DJ |
| Location | e.g. Makati |
| Date | The performance date |
| Budget | In pesos (₱) |
| Description | Set length, equipment, what you need |

→ **Post gig**. The gig appears on the gig board immediately.

### 4.2 Manage your gigs

*Find gigs* → open one of yours. As the owner you also get:

- **Edit** (only while the gig is still open)
- **View applicants** — a list of everyone who applied
- **Accept** / **Reject** on each applicant
- **Mark completed** (once the gig is booked)
- **Cancel gig**

### 4.3 Accept an applicant

Click **Accept** next to one applicant. In a single database transaction the
gig becomes **booked** and every other pending application is automatically
**rejected**. The accepted musician sees the change on *My applications*
straight away.

You can only accept on a gig you posted, and only while the gig is open.

### 4.4 Complete and review

Click **Mark completed** after the performance. Both sides can then leave a
review. Your review updates the musician's average rating, which is shown on
their profile in the directory.

### 4.5 Dashboard

*Dashboard* shows your open / booked / completed / cancelled gig counts and
how many applicants are waiting for your decision.

---

## 5. Recruiter guide

Demo account: **star@label.ph** / `password123`

### 5.1 Browse musicians

**Hire musicians** opens the directory. Filter by name or bio, genre,
location, maximum rate, and *Available now*.

### 5.2 Send an invite

Open a musician → write a short message (why now, what for) → **Send
invite**. The musician sees it under *Invites* and can accept or decline. You
cannot send a second invite to the same musician while one is pending, and you
cannot invite yourself.

### 5.3 Dashboard

*Dashboard* shows how many invites you have sent, and how many were accepted
or declined.

---

## 6. Reference: all screens

| Screen | Route | What it is for |
| --- | --- | --- |
| Home | `/` | Hero, search strip, featured talent, open gigs, music, sign-up call to action |
| Sign up | `/signup` | Create an account with a role |
| Log in | `/login` | Sign in |
| Forgot password | `/forgot-password` | Request a reset link |
| Reset password | `/reset-password?token=…` | Set a new password |
| Gig board | `/gigs` | Browse and filter gigs |
| Post a gig | `/gigs/new` | Create a gig |
| Gig detail | `/gigs/:id` | View a gig; apply, manage applicants, complete, review |
| Edit a gig | `/gigs/:id/edit` | Edit an open gig you own |
| Musician directory | `/musicians` | Browse and filter musicians |
| Musician profile | `/musicians/:id` | View a musician, their reviews, and send an invite |
| Discover music | `/songs` | Browse tracks from the community |
| Dashboard | `/dashboard` | Role-specific counts and recent activity |
| My applications | `/applications/mine` | Track and withdraw applications |
| My profile | `/profile/me` | Edit your musician profile |
| Invites | `/invites/mine` | Accept or decline invites |

---

## 7. Troubleshooting for users

| Problem | What to do |
| --- | --- |
| "Could not connect to the API" | The backend is not running — start `run_backend.cmd` and check http://127.0.0.1:8001/health |
| "You're going a bit fast" | The write rate limit was reached (10–20 writes per hour). Wait a little and try again. |
| "Session expired. Please log in again." | Your session was revoked — this happens after logging out or resetting your password in another browser. |
| The page is blank | Run `flutter clean` then `flutter pub get`, then restart `run_frontend.cmd` |
| No gigs or musicians visible | The database is empty — run `python -m app.seed --force` in `backend/` |
