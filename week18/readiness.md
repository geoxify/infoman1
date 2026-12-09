# INFOMAN1 Week 18 — Release-Readiness Audit (`readiness.md`)

**Assessment Slot:** Separate Ongoing Assessment 6 — Administrative Release-Readiness Audit *(not a feature milestone or duplicate of Final Exam rubric points)*  
**Course:** Information Management 1 (`INFOMAN1`)  
**Student:** Geoff Benedict P. Cariño (`2511028`)  
**INFOMAN1 Folder:** [`https://github.com/geoxify/infoman1/tree/main/week18`](https://github.com/geoxify/infoman1/tree/main/week18)  
**Linked WEBDEV2 Release Branch:** [`https://github.com/geoxify/webdev2/tree/finals`](https://github.com/geoxify/webdev2/tree/finals)

---

## 1. Requirement-to-Document & Video Timestamp Map (Lecture Readiness)

| Final Exam Requirement | Document / SQL Artifact | Video Chapter & Target Time |
|---|---|---|
| Identity, problem, repository paths & release setup order | [`submission.md`](./submission.md), [`setup.md`](./setup.md), [`release/README_EXECUTION_ORDER.md`](./release/README_EXECUTION_ORDER.md) | Ch. 1 (`00:00 – 01:30`) |
| Relational design, ERD, keys, functional dependencies, 3NF & delete policies | [`lecture.md`](./lecture.md) §1, [`release/schema.sql`](./release/schema.sql), [`release/auth_schema.sql`](./release/auth_schema.sql) | Ch. 2 (`01:30 – 03:00`) |
| Persisted CRUD, input/constraint rejection & delete behavior | [`test_matrix.md`](./test_matrix.md), [`release/seed.sql`](./release/seed.sql), [`release/verification.sql`](./release/verification.sql) | Ch. 4 (`04:30 – 06:30`) |
| Least-privilege runtime (`vetclinic_app`) & view-only report (`vetclinic_report` + `REVOKE`) | [`lecture.md`](./lecture.md) §4, [`release/access_control.sql`](./release/access_control.sql) | Ch. 5 (`06:30 – 08:30`) |
| Joined SQL views (`v_veterinarian_workload`), atomic commit/rollback & `SAVEPOINT` | [`lecture.md`](./lecture.md) §2–3, [`release/views.sql`](./release/views.sql), [`release/transactions_and_savepoint.sql`](./release/transactions_and_savepoint.sql) | Ch. 6 (`08:30 – 10:45`) |
| Executed tests, defect diagnosis, backup/restore verification & technical explanation | [`lecture.md`](./lecture.md) §5, [`test_matrix.md`](./test_matrix.md), [`release/backup_restore_setup.sql`](./release/backup_restore_setup.sql), [`release/backup_sanitized.sql`](./release/backup_sanitized.sql) | Ch. 7 (`10:45 – 12:30`) |

---

## 2. Individual Ownership & Known-Limitations Declaration (Lecture Readiness)

- **Individual Authorship:** Geoff Benedict P. Cariño (`2511028`, `geoxify`) authored 100% of the SQL scripts, schema migrations, test suites, documentation, and full-stack integration individually.
- **Known Limitations Declared:**
  1. Consultation fees are simulated MySQL clinic billing values (`DECIMAL(10,2)`) with no external payment gateway.
  2. `clinic_user` accounts are administrator-provisioned locally (`ClinicUserSeeder` opt-in or SQL insert), not self-registered.
  3. On MySQL `26.7.0`, `mysqldump --single-transaction` requires `FLUSH_TABLES`; minimally privileged backups without `FLUSH_TABLES` run during a frozen DDL window using `--no-tablespaces --set-gtid-purged=OFF --skip-add-locks`.

---

## 3. Repository Paths, Required Files & Permissions Checklist (Lab Readiness)

| Check Item | Verification Result |
|---|---|
| `infoman1/week18/` folder created on `main` without modifying `week13`–`week17` | `[x]` Verified |
| `release/` SQL bundle complete (`schema.sql`, `auth_schema.sql`, `seed.sql`, `views.sql`, sanitized `access_control.sql`, `backup_restore_setup.sql`, `backup_sanitized.sql`, `transactions_and_savepoint.sql`, `verification.sql`, `test_schema_sync.sql`, `env.example`, `application-release.properties`, `application-local.properties.example`, `README_EXECUTION_ORDER.md`) | `[x]` Verified |
| `submission.md`, `lecture.md`, `setup.md`, `test_matrix.md`, `evidence/`, `readiness.md` present | `[x]` Verified (`DB-T01`–`DB-T16` captured in `evidence/`) |
| Cross-referenced `webdev2` branch `finals` (`https://github.com/geoxify/webdev2/tree/finals`) accessible | `[x]` Verified (`finals` and `main` pushed to `origin`) |
| Zero plaintext passwords or private user data committed | `[x]` Verified (sanitized templates and redacted `backup_sanitized.sql` only) |

---

## 4. Video Unlisted Playback & Setup Artifacts Check (Lab Readiness)

- **Setup & Configuration Artifacts Present:** [`setup.md`](./setup.md), [`release/README_EXECUTION_ORDER.md`](./release/README_EXECUTION_ORDER.md), [`release/env.example`](./release/env.example), [`release/application-release.properties`](./release/application-release.properties), [`release/application-local.properties.example`](./release/application-local.properties.example).
- **Unlisted YouTube Video Pre-Submission Check (Complete Before Submitting to Moodle):**
  - `[x]` Final video URL (`https://youtu.be/ZN1kw8q1MbE`) and chapter index linked in [`submission.md`](./submission.md).
  - `[x]` **Unlisted** visibility, clear audio/readability, and **signed-out / Incognito** playback verified before submitting on Moodle.

---

## 5. Change Log

- **`2026-12-10` (Final Week 18 polish):** Checked off verified Incognito YouTube playback in `readiness.md`; synced `release/application-release.properties` with `webdev2` (`app.seed.pets.enabled=${SEED_DEMO_PETS:false}`); updated `lecture.md` ERD (`OWNER |o--o{ PET`) and privilege table to accurately document the separate `vetclinic_test.*` JUnit database grant and `ddl-auto=none` choice; added `vetclinic_test` test-DB grant notes and `backup_sanitized.sql` `DELETE FROM clinic_user;` caveat to `setup.md` and `release/README_EXECUTION_ORDER.md`; clarified `DB-T14`/`DB-T15` (`vetclinic_restore_check` count provenance and `VIEWS` schema order) in `test_matrix.md`.
