# Musika — Complete System Plan

> **One document for the whole project:** what Musika is, what it does, how it
> is built, how it is tested, and how it is intended to earn money.
>
> **Academic notice.** Musika is a school project. The implemented system does
> **not** handle money in any form. The revenue section below is a proposed
> business model for a future launch — it is not implemented in the code.

---

## 1. Project overview

| | |
| --- | --- |
| **Project title** | Musika: Gig-Matching System for Local Musicians |
| **Tagline** | Good music. Great people. Find your mix. |
| **Type** | Web-based marketplace (academic prototype) |
| **Currency** | Philippine peso (₱) |
| **Users** | Musicians, venues/clients, recruiters |

Musika connects local Filipino musicians with the venues and recruiters who
hire them. A client posts a gig, musicians apply, the client accepts one
applicant, and after the performance both sides leave a review. Recruiters can
also invite musicians directly.

**Problem being solved**

Independent and local musicians earn inconsistently because they have limited
access to paid gigs, limited reach, and little visibility for their work.
Venues and recruiters, in turn, have no simple place to find and compare local
talent.

**Solution**

One web app to get **booked, recruited, and visible** — honest rates in ₱,
verified reviews, and no middleman.

---

## 2. Scope

### In scope (implemented)

- Three roles: musician, client (venue/organiser), recruiter (label/producer)
- Sign up, log in, log out, refresh tokens, single-use password reset
- Musician profiles: genres, bio, minimum rate in ₱, availability, demo link
- Profile photos for every role, validated on the server
- Gig board with filters
- Gig posting, editing, cancelling, completing
- Applications: apply, withdraw, accept, reject
- Invites: send, accept, decline
- Reviews: 1–5 stars + comment, only after a completed gig
- Role-based dashboards
- Notification centre in the header bell
- Shared design system across every screen
- Flutter web front end + FastAPI/PostgreSQL back end
- Seed data, automated tests, and documentation

### Out of scope (limitations)

- Real payments, commissions, or subscriptions
- Public hosting or a custom domain
- Messaging, push notifications, email notifications
- Audio or video upload
- Identity verification
- Native Android/iOS apps
- Data Privacy Act review (no real personal data is collected)

---

## 3. Roles and permissions

| Role | Who they represent | What they can do |
| --- | --- | --- |
| **Musician** | Solo artists, bands, session players | Edit profile and photo, browse gigs, apply with a message and demo link, withdraw, accept/decline invites, review a client |
| **Client** | Bars, venues, event organisers | Post and manage gigs, view applicants, accept/reject, mark complete, review the musician |
| **Recruiter** | Labels, producers | Browse the musician directory, send invites, track responses, post gigs too |

**There is deliberately no admin role.** Every rule is enforced against a
role: only the gig owner accepts, only musicians apply, reviews only after
completion, and one account cannot touch another's photo. A back-office account
that could bypass those rules would hide the permission model the project is
meant to demonstrate.

---

## 4. Core user flow

1. A **client** posts a gig (title, genre, location, date, budget in ₱).
2. A **musician** applies with a message and an optional demo link.
3. The **client** accepts one applicant → the gig becomes **booked** and every
   other pending application is **rejected**, in one database transaction.
4. The client marks the gig **complete**.
5. Both sides leave a **review** (1–5 stars + comment); the musician's average
   rating updates.
6. A **recruiter** can also invite a musician directly; the musician accepts or
   declines.

---

## 5. Feature list

| Area | Features |
| --- | --- |
| **Accounts** | Sign up (role choice), login, logout with token revocation, refresh-token rotation, forgot/reset password |
| **Gigs** | Board with filters, detail page, post, edit, cancel, complete, my gigs |
| **Applications** | Apply, withdraw, view my applications, accept, reject |
| **Invites** | Send from the musician directory, view mine, accept, decline |
| **Reviews** | 1–5 stars + comment after a completed gig, shown on profiles and gigs |
| **Profiles** | Musician genres, bio, rate, availability, demo link; profile photo upload for all roles |
| **Dashboards** | Role-specific summary of what needs attention |
| **Notifications** | Header bell with waiting items and recent activity |
| **Discovery** | Musician directory, song discovery page, homepage sections |
| **Pricing** | Public Year-1 pricing page: musicians free, Founding Venue Pass, boosts, venue-only booking fee, optional plans, fee calculator (informational — no payments processed) |
| **Design** | Dark canvas, mint accent, pill actions, responsive layouts, reduced-motion support |

---

## 6. Technical architecture

| Layer | Technology |
| --- | --- |
| **Front end** | Flutter web (Dart), Riverpod, go_router, Dio |
| **Back end** | FastAPI (Python 3.12+), SQLAlchemy async, Pydantic |
| **Database** | PostgreSQL 16, Alembic migrations |
| **Auth** | JWT access + refresh tokens, revocable sessions, bcrypt password hashing |
| **Uploads** | Server-validated profile photos (magic-byte sniffing, size limit, generated filenames) |
| **Deployment prep** | Dockerfile, `start.sh` migrations-on-deploy, Render blueprint, production config guard |

**High-level flow**

```
Browser (Flutter web)
        │  HTTPS / JSON
        ▼
FastAPI REST API  ──►  PostgreSQL
        │
        └──►  Local/remote photo storage
```

**Main backend modules**

- `backend/app/routers/` — auth, musicians, gigs, applications, invites, reviews, dashboard, photos
- `backend/app/schemas/` — request/response models; lists return `{items, total, limit, offset}`
- `backend/app/models/` — users, musician_profiles, gigs, applications, invites, reviews, password_reset_tokens
- `backend/alembic/` — schema migrations

**Main frontend modules**

- `frontend/lib/core/` — theme, API client with 401 refresh, token storage, router, shared widgets
- `frontend/lib/features/` — home, gigs, musicians, dashboard, profile, applications, invites, reviews, songs
- `frontend/assets/fonts/` — bundled Inter font (no CDN dependency)

---

## 7. Data model (summary)

| Table | Purpose |
| --- | --- |
| `users` | Account, role, name, email, password hash, photo |
| `musician_profiles` | Genres, bio, minimum rate, availability, demo link, average rating |
| `gigs` | Title, genre, location, date, budget, status, owner |
| `applications` | Gig + musician, message, demo link, status |
| `invites` | Recruiter + musician, gig (optional), message, status |
| `reviews` | Gig + reviewer + reviewee, rating, comment |
| `password_reset_tokens` | Single-use reset tokens |

Key business rules are enforced in the database/API, not only in the UI:
one acceptance per gig, no duplicate applications, reviews only after
completion, and ownership checks on every write.

---

## 8. Security and quality

- JWT access tokens with refresh rotation and server-side revocation
- Passwords hashed with bcrypt
- Role and ownership checks on every protected route
- Password-reset tokens are single-use and expire
- Profile photos validated by real file type, size, and server-generated name
- Rate limiting on sensitive write endpoints
- Production config guard aborts on weak secrets or wildcard CORS

### Testing (current state)

| Suite | Result |
| --- | --- |
| Backend pytest | 82 passed |
| Frontend widget tests | 169 passed |
| API acceptance | 21/21 passed |
| Auth acceptance | 9/9 passed |
| Feature audit | 37/37 checks passed |
| Role matrix | 47 steps |
| Manual test cases | 37 documented |

---

## 9. Revenue model — Year 1

> **Proposed, not implemented.** The system handles no money. Every price is
> informational only. The single source of truth is
> `frontend/lib/core/config/pricing_config.dart`.

**Principle:** Musicians are free. Venues pay only when they get value.

### 9.1 Year-1 timeline

| Stage | When | Product / rule |
| --- | --- | --- |
| **Pilot** | Months 1–2 | Free for everyone. Optional Founding Venue Pass ₱299 one-time. |
| **Boosts** | From Month 3 | ₱199 / 7 days; ₱499 / 30 days; ₱299 genre spotlight. |
| **Booking fee** | From Month 6 | 3% of the budget, ₱100–₱500, venue only. |
| **Plans** | After repeat usage | Musician Pro and venue/recruiter plans. |
| **Later** | About 50+ bookings/month | In-app payment: 3% venue + 2% musician. |

### 9.2 Founding Venue Pass — ₱299 one-time

- Founding venue badge
- 2 free 7-day boosts (worth ₱398)
- Priority onboarding support
- Optional, Months 1–2 only

### 9.3 Featured boosts — from Month 3

| Product | Price | What it does |
| --- | ---: | --- |
| Boost 7 days | **₱199** | Pins a gig for a week |
| Boost 30 days | **₱499** | Pins for a month + genre highlight |
| Genre spotlight | **₱299** | Features the gig in a genre row |

If a boosted gig gets zero applications in 7 days, the boost is extended by
7 days free.

### 9.4 Booking success fee — from Month 6

- **3%** of the gig budget
- **Minimum ₱100**
- **Maximum ₱500**
- Paid by the **venue only**
- Charged when a booking is confirmed
- Refunded if the gig is cancelled
- Musicians keep 100% in Year 1

Examples:

| Budget | Fee | Venue pays | Musician receives |
| ---: | ---: | ---: | ---: |
| ₱6,000 | ₱180 | ₱6,180 | ₱6,000 |
| ₱15,000 | ₱450 | ₱15,450 | ₱15,000 |
| ₱50,000 | ₱500 (cap) | ₱50,500 | ₱50,000 |

### 9.5 Optional plans — only after repeat usage

| Plan | Price | Trigger |
| --- | ---: | --- |
| Musician Pro | **₱99/month** | Highlighted profile, priority, extra demos |
| Venue Starter | **₱499/month** | A venue posts 3+ gigs a month |
| Venue Pro | **₱999/month** | Unlimited posting |
| Recruiter | **₱799/month** | Repeat invites and hiring |

### 9.6 Later — in-app payment (about 50+ bookings/month)

- **3% from the venue + 2% from the musician**
- The musician's **first 3 gigs are free**
- Money is held until the gig is complete
- Payment processor fees apply
- Not implemented in the prototype

### 9.7 How the owner gets paid

- **Founding Venue Pass**, **boosts** and **plans** are paid directly to
  Musika.
- The **booking success fee** is charged to the venue when a booking is
  confirmed and refunded if the gig is cancelled.
- The later in-app phase would deduct the 3% + 2% from the held payment.
- The prototype itself never processes or stores money.

### 9.8 Main risks

- **Leakage:** venues and musicians can move to Messenger and skip the fee.
- **Payment processor fees** reduce the later in-app margin.
- **Refunds and cancellations** need clear handling.
- **Low booking volume** makes the success fee hard to collect.
- **Boost adoption** may be lower than expected.

### 9.9 Cost structure (hypothetical)

- Hosting: API + PostgreSQL + CDN
- Payment processor fees (later phase)
- Marketing and community promotion
- Support and operations
- Development time
- Stream/audio hosting if demo uploads grow

### 9.10 Key metrics to watch

- Venues onboarded
- Active musicians
- Gigs posted per month
- Applications per gig
- Gigs booked per month
- Average gig value
- Boosts sold
- Founding Venue Passes sold
- Booking fees charged
- Leakage rate
- Repeat hiring rate

> All figures are starting hypotheses for this academic prototype, not
> financial advice. The system handles no money.

---

## 10. Roadmap

| Phase | Focus | Status |
| --- | --- | --- |
| **1. Core prototype** | Accounts, gigs, applications, invites, reviews, dashboards | Done |
| **2. Design system** | Shared UI, responsive layouts, motion, accessibility | Done |
| **3. Hardening** | Auth refresh/revocation, photo validation, rate limits, tests | Done |
| **4. Documentation** | User manual, test report, diagrams, usability kit | Done |
| **5. Pilot** | Real venues/musicians, free usage, measure booked gigs | Future |
| **6. Monetisation** | Founding Venue Pass, boosts, venue-only booking fee (3%, ₱100–₱500) | Future |
| **7. Subscriptions** | Musician Pro, venue/recruiter plans, later in-app payment (3% venue + 2% musician) | Future |

---

## 11. Demo accounts

Password for all: `password123`

| Email | Role | Name |
| --- | --- | --- |
| `luna@musika.ph` | musician | Luna Acoustic |
| `kiko@musika.ph` | musician | DJ Kiko Beats |
| `marco@musika.ph` | musician | Marco Mendoza |
| `aria@musika.ph` | musician | Aria Santos |
| `sunset@bar.ph` | client | Sunset Bar |
| `club@cebubeats.ph` | client | Cebu Beats Club |
| `star@label.ph` | recruiter | Star Label PH |
| `opm@records.ph` | recruiter | OPM Records |

---

## 12. How to run

```powershell
run_all.cmd
```

Then open **http://127.0.0.1:3000** and log in with
`luna@musika.ph` / `password123`.

- API docs: http://127.0.0.1:8001/docs
- Health: http://127.0.0.1:8001/health

---

## 13. Related documents

| Document | Contents |
| --- | --- |
| `docs/business-model.md` | Revenue model and pricing in detail |
| `docs/lean-canvas.md` | Background business concept |
| `docs/design-system.md` | Design tokens, typography, motion |
| `docs/user-manual.md` | Step-by-step guide for each role |
| `docs/test-report.md` | Automated test results and coverage |
| `docs/manual-test-cases.md` | 37 manual test cases |
| `docs/diagrams.md` | Use-case, ERD, architecture, flowchart |
| `docs/future-work/deploy.md` | Deployment and launch preparation |
