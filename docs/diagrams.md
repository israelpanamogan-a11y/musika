# Musika — System diagrams

All diagrams are [Mermaid](https://mermaid.js.org) so they stay in version
control as text and render directly on GitHub. To export as images for the
paper, paste each block into <https://mermaid.live> or run `mmdc` from
[Mermaid CLI](https://github.com/mermaid-js/mermaid-cli).

The schema shown here is generated from the live database and matches the
Alembic migrations (`0001_initial`, `0002_auth_hardening`).

---

## 1. Use-case diagram

![Use-case diagram](diagrams/musika-use-case.png)

```mermaid
graph LR
    classDef actor fill:#0F1312,stroke:#00E5A0,color:#F6F9F8,stroke-width:1.5px
    classDef uc fill:#111614,stroke:#1D2422,color:#F6F9F8

    M["Musician"]:::actor
    C["Client<br/>(venue / organiser)"]:::actor
    R["Recruiter<br/>(label / producer)"]:::actor

    subgraph System["Musika System"]
        UC1["Sign up / log in"]:::uc
        UC2["Reset password"]:::uc
        UC3["Browse gig board"]:::uc
        UC4["Search musicians"]:::uc
        UC5["Edit own profile"]:::uc
        UC6["Post a gig"]:::uc
        UC7["Manage own gig<br/>(edit / cancel / complete)"]:::uc
        UC8["View applicants"]:::uc
        UC9["Accept / reject an application"]:::uc
        UC10["Apply to a gig"]:::uc
        UC11["Withdraw own application"]:::uc
        UC12["Send an invite"]:::uc
        UC13["Accept / decline an invite"]:::uc
        UC14["Leave a review"]:::uc
        UC15["View dashboard"]:::uc
    end

    M --> UC1
    M --> UC2
    M --> UC3
    M --> UC4
    M --> UC5
    M --> UC10
    M --> UC11
    M --> UC13
    M --> UC14
    M --> UC15

    C --> UC1
    C --> UC2
    C --> UC3
    C --> UC4
    C --> UC6
    C --> UC7
    C --> UC8
    C --> UC9
    C --> UC14
    C --> UC15

    R --> UC1
    R --> UC2
    R --> UC3
    R --> UC4
    R --> UC12
    R --> UC15
```

**Reading it:** a line means the role can perform that use case. The dashed
"extends" relationship in the flowcharts below shows where one use case depends
on another (for example, *Accept an application* extends *Manage own gig*,
because only the owner may accept).

---

## 2. Entity-relationship diagram

![Entity-relationship diagram](diagrams/musika-erd.png)

```mermaid
erDiagram
    USERS ||--o| MUSICIAN_PROFILES : "has (role=musician)"
    USERS ||--o{ GIGS : "posts (client_id)"
    USERS ||--o{ APPLICATIONS : "applies (musician_id)"
    USERS ||--o{ INVITES : "sends (recruiter_id)"
    USERS ||--o{ INVITES : "receives (musician_id)"
    USERS ||--o{ REVIEWS : "writes (from_user_id)"
    USERS ||--o{ REVIEWS : "receives (to_user_id)"
    USERS ||--o{ PASSWORD_RESET_TOKENS : "requests"
    GIGS ||--o{ APPLICATIONS : "has"
    GIGS ||--o{ REVIEWS : "is reviewed in"

    USERS {
        uuid id PK
        user_role role "musician, client or recruiter"
        varchar name
        varchar email UK
        varchar password_hash "bcrypt"
        varchar location
        int token_version "bump revokes all refresh tokens"
        timestamptz created_at
        timestamptz updated_at
    }

    MUSICIAN_PROFILES {
        uuid user_id PK "primary key, also FK to users"
        varchar_array genres
        text bio
        numeric rate_min "PHP"
        boolean available
        varchar demo_link
        timestamptz created_at
        timestamptz updated_at
    }

    GIGS {
        uuid id PK
        uuid client_id FK
        varchar title
        varchar genre_needed
        varchar location
        date date
        numeric budget "PHP"
        text description
        gig_status status "open|booked|completed|cancelled"
        timestamptz created_at
        timestamptz updated_at
    }

    APPLICATIONS {
        uuid id PK
        uuid gig_id FK
        uuid musician_id FK
        text message
        varchar demo_link
        application_status status "pending|accepted|rejected|withdrawn"
        timestamptz created_at
        timestamptz updated_at
    }

    INVITES {
        uuid id PK
        uuid recruiter_id FK
        uuid musician_id FK
        text message
        invite_status status "sent|accepted|declined"
        timestamptz created_at
        timestamptz updated_at
    }

    REVIEWS {
        uuid id PK
        uuid from_user_id FK
        uuid to_user_id FK
        uuid gig_id FK
        integer rating "CHECK 1..5"
        text comment
        timestamptz created_at
        timestamptz updated_at
    }

    PASSWORD_RESET_TOKENS {
        uuid id PK
        uuid user_id FK
        varchar token_hash UK "SHA-256, never the raw token"
        timestamptz expires_at
        timestamptz used_at "NULL until consumed"
        timestamptz created_at
    }
```

**Enums.** Four native PostgreSQL enum types hold the status fields:
`user_role`, `gig_status`, `application_status`, `invite_status`.

**Constraints that protect the business rules**

| Constraint | Rule it enforces |
| --- | --- |
| `uq_applications_gig_id_musician_id` | A musician can apply to a gig only once |
| `uq_reviews_from_user_id_to_user_id_gig_id` | One review per reviewer, per reviewee, per gig |
| `ck_reviews_rating_range` | Rating is between 1 and 5 |
| `uq_invites_pending` (partial index) | Only one *pending* invite per recruiter–musician pair |
| `fk_*_ondelete CASCADE` | Deleting a user removes their dependent rows |
| `ix_users_email` (unique) | One account per email address |

---

## 3. System architecture

![System architecture diagram](diagrams/musika-architecture.png)

```mermaid
graph TB
    subgraph Client["Client tier (browser)"]
        UI["Flutter web app<br/>Riverpod · go_router · Dio"]
    end

    subgraph Server["Application tier (FastAPI, ASGI)"]
        MW["Middleware<br/>CORS · error envelope"]
        AUTH["Auth router<br/>signup · login · refresh · logout<br/>forgot/reset password"]
        RES["Resource routers<br/>musicians · gigs · applications<br/>invites · reviews · dashboard"]
        BIZ["Business-rule layer<br/>ownership · role · state checks"]
        SEC["Security layer<br/>bcrypt · JWT · rate limits"]
        ORM["SQLAlchemy 2 (async)"]
        MGMT["Alembic migrations"]
    end

    subgraph Data["Data tier"]
        PG[("PostgreSQL 16<br/>7 tables · 4 enums<br/>trigram + GIN indexes")]
    end

    subgraph Quality["Quality tier"]
        PT["pytest suite"]
        PA["acceptance.py<br/>21 checks"]
        PB["acceptance_auth.py<br/>9 checks"]
        FW["Flutter widget tests"]
    end

    UI -->|"HTTPS / JSON"| MW
    MW --> AUTH
    MW --> RES
    AUTH --> BIZ
    RES --> BIZ
    BIZ --> SEC
    BIZ --> ORM
    ORM -->|"asyncpg"| PG
    MGMT -.->|upgrade head| PG
    PG --> ORM

    PT -.->|verifies| Server
    PA -.->|end-to-end| Server
    PB -.->|end-to-end| Server
    FW -.->|verifies| UI
```

**Request path.** Browser → CORS + error envelope → router → business-rule
layer → security layer → SQLAlchemy async → PostgreSQL. Every response uses the
same error envelope, `{"detail": ..., "code": ...}`.

**Why the business rules live server-side.** The web client only *displays*
state; it never decides it. Every rule in the use-case table above is enforced
in the API layer, so a caller cannot bypass the interface and still break an
invariant. The acceptance scripts prove this by calling the API directly.

---

## 4. Flowchart — the apply → accept → complete → review loop

![Flowchart of the apply, accept, complete and review loop](diagrams/musika-flowchart.png)

```mermaid
flowchart TD
    START([Musician finds an open gig]) --> APPLY[Submits application<br/>message + optional demo link]
    APPLY --> CHECK1{Is the applicant<br/>a musician?}
    CHECK1 -->|No| ERR1[403 Forbidden]
    CHECK1 -->|Yes| CHECK2{Is it the musician's<br/>own gig?}
    CHECK2 -->|Yes| ERR1
    CHECK2 -->|No| CHECK3{Is the gig<br/>still open?}
    CHECK3 -->|No| ERR2[409 Conflict]
    CHECK3 -->|Yes| CHECK4{Already applied?}
    CHECK4 -->|Yes| ERR2
    CHECK4 -->|No| PEND[(Application created<br/>status = pending)]

    PEND --> VIEW[Client opens View applicants<br/>only the gig owner may]
    VIEW --> DECIDE{Accept or reject?}

    DECIDE -->|Reject| REJ[(Application = rejected<br/>gig stays open)]
    DECIDE -->|Accept| LOCK[[BEGIN TRANSACTION<br/>SELECT gig FOR UPDATE]]
    LOCK --> LOCKCHK{Gig still open<br/>and application pending?}
    LOCKCHK -->|No| ROLLBACK[[ROLLBACK<br/>409 Conflict]]
    LOCKCHK -->|Yes| BOOK[Gig status = booked]
    BOOK --> ACC[Chosen application = accepted]
    ACC --> OTHERS[(All other pending applications<br/>= rejected)]
    OTHERS --> COMMIT[[COMMIT]]
    COMMIT --> NOTIFY[Musician sees status = accepted<br/>on My applications]

    BOOK --> COMPLETE[Client marks gig complete]
    COMPLETE --> REV1{Review by client}
    REV1 --> R1{Qig completed<br/>and participant?}
    R1 -->|Yes| SAVEC[(Review saved<br/>rating 1-5 + comment)]
    R1 -->|No| ERR3[400 / 403 / 409]
    SAVEC --> REV2{Review by musician}
    REV2 -->|Yes| SAVEM[(Review saved)]
    REV2 -->|No| ERR3
    SAVEM --> RATING[Musician average rating<br/>recalculated]
    RATING --> DONE([Gig closed])

    ERR1 --> END([Error returned to client])
    ERR2 --> END
    ERR3 --> END
    ROLLBACK --> END
    REJ --> END
```

**Why the transaction matters.** The accept path is the only place where two
rows change together (the gig *and* the applications). Locking the gig row
with `SELECT … FOR UPDATE` means two clients accepting two applicants at the
same time cannot both succeed — the second transaction waits, then sees the gig
is already `booked` and rolls back. Without the lock, a gig could be
double-booked. This is verified by
`test_accept_double_accept_and_after_cancel` in
`backend/tests/test_applications.py`.
