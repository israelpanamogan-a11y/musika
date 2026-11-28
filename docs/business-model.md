# Business model & pricing — Year 1

> **Academic prototype.** The system does **not** process or store any money.
> No payment, commission, subscription, boost or booking fee is charged. Every
> price below is proposed and informational only. See
> `docs/academic-use-notice.md`.

## The Year-1 principle

**Musicians are free. Venues pay only when they get value.**

- Musicians keep **100%** of the agreed gig fee.
- Venues pay for optional visibility first, then a small success fee once the
  platform is bringing bookings.
- The prototype never handles the money.

All prices are in Philippine pesos (₱). The single source of truth in the app
is `frontend/lib/core/config/pricing_config.dart`.

---

## Year-1 timeline

| Stage | When | What happens |
| --- | --- | --- |
| **Pilot** | Months 1–2 | Everything free. Optional **Founding Venue Pass — ₱299 one-time**. |
| **Boosts** | From Month 3 | **₱199** for 7 days, **₱499** for 30 days, **₱299** for a genre spotlight. |
| **Booking fee** | From Month 6 | **3%** of the gig budget, **₱100–₱500**, paid by the venue only. |
| **Plans** | Only after repeat usage | Musician Pro and venue/recruiter plans. |
| **Later** | About 50+ bookings/month | In-app payment: **3% venue + 2% musician**; first 3 musician gigs free. |

---

## 1. Founding Venue Pass — ₱299 one-time (Months 1–2)

An optional early-venue package:

- Founding venue badge
- **2 free 7-day boosts** (worth **₱398**)
- Priority onboarding support
- No obligation to buy

## 2. Featured boosts — from Month 3

| Product | Price | What the venue gets |
| --- | ---: | --- |
| **Boost — 7 days** | **₱199** | Gig pinned to the top for a week |
| **Boost — 30 days** | **₱499** | Pinned for a month + genre highlight |
| **Genre spotlight** | **₱299** | Featured in the chosen genre row |

**Zero-application guarantee:** if a boosted gig gets no applications in
7 days, the boost is extended by another 7 days for free.

## 3. Booking success fee — from Month 6

- **3%** of the gig budget
- **Minimum ₱100**
- **Maximum ₱500**
- Paid by the **venue only**
- Charged when a booking is **confirmed**
- **Refunded** if the gig is cancelled
- Musicians pay **nothing** in Year 1

Examples:

| Gig budget | Booking fee | Venue pays | Musician receives |
| ---: | ---: | ---: | ---: |
| ₱6,000 | **₱180** | ₱6,180 | **₱6,000** |
| ₱15,000 | **₱450** | ₱15,450 | **₱15,000** |
| ₱50,000 | **₱500** (cap) | ₱50,500 | **₱50,000** |

The app calculates this with:

```text
bookingFee(budget) = clamp(round(budget * 0.03), 100, 500)
```

## 4. Optional plans — only after repeat usage

| Plan | Price | When it makes sense |
| --- | ---: | --- |
| **Musician Pro** | **₱99/month** | Highlighted profile, directory priority, extra demo slots |
| **Venue Starter** | **₱499/month** | A venue posts 3+ gigs a month |
| **Venue Pro** | **₱999/month** | Unlimited posting |
| **Recruiter** | **₱799/month** | Repeat invites and hiring |

These are not Year-1 requirements. They launch only when the usage repeats
enough to justify them.

## 5. Later — in-app payment (about 50+ bookings/month)

- **3% from the venue + 2% from the musician**
- The musician's **first 3 gigs are free**
- Money is held until the gig is marked complete
- Payment processor fees apply
- This is **not implemented** in the prototype

---

## Why this fits a Year-1 site

- **Musicians stay free**, which protects the scarce supply side.
- **Venues pay only for value**: visibility first, then a small success fee.
- The **₱100–₱500 cap** keeps the fee predictable on both small and large gigs.
- **Boosts and the Founding Pass** bring revenue before the booking fee starts.
- **Plans wait** until there is evidence of repeat usage.

## Main risks

- **Leakage:** after a match, the venue and musician can move to Messenger and
  skip the fee. This is why in-app payment is a later phase, not the Year-1
  starting point.
- **Payment processor fees** reduce the net fee once payments are live.
- **Refunds and cancellations** must be handled cleanly.
- **Low booking volume** makes even a small fee hard to collect.
- **Boost adoption** may be lower than expected; the zero-application extension
  protects the venue but costs the platform time.

## Retired assumption

The earlier flat **8–10% commission** and **5% musician + 5% venue** split are
**not** part of the Year-1 model. They are retired for this phase and are not
shown as current pricing in the app. Only the later in-app phase (3% venue +
2% musician) is planned.

> All figures are starting hypotheses for a school project, not financial
> advice. The system handles no money.
