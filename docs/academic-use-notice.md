# Academic use notice

**Musika is a school project.** It is a prototype built for academic evaluation
(requirements analysis, database design, API development, front-end development,
testing, and documentation).

- **All data in the system is fictional.** Every account, musician profile, gig,
  application, invite, and review is seed data created for demonstration.
- **Do not enter real personal information.** The system is not deployed publicly
  and has not been reviewed against the Data Privacy Act of 2012 (Republic Act
  No. 10173). There is no privacy policy or terms of service because the system
  is not operating as a service to real people.
- **The demo accounts are shared.** Anyone using the seeded accounts can edit
  the same data, so treat the data as disposable and reseed it freely
  (`python -m app.seed --force`).
- **No payments are handled** and no money moves through the system. Budgets and
  rates are peso values shown for realism only.

If this project is ever extended beyond coursework, it would need, at minimum:
a real privacy policy and terms of service, a Data Privacy Act compliance
review, authentication hardening (secret management, revocable sessions,
a distributed rate limiter), monitoring, and secure handling of real personal
data. See `docs/future-work/` for the full list of what a launch would require.
