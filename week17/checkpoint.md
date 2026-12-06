# INFOMAN1 Week 17 — F5: Reproducible Database Release & Handoff (Checkpoint)

**Course:** Information Management 1 (`INFOMAN1`)  
**Milestone:** F5 — Reproducible Database Release and Handoff (Week 17)  
**Student:** Geoff Benedict P. Cariño (`2511028`)  
**INFOMAN1 Folder:** [`https://github.com/geoxify/infoman1/tree/main/week17`](https://github.com/geoxify/infoman1/tree/main/week17)  
**Linked WEBDEV2 Release Branch:** [`https://github.com/geoxify/webdev2/tree/week17`](https://github.com/geoxify/webdev2/tree/week17) (Spring Boot + Vanilla JS root application)

---

## 1. Requirement → File → Verification Matrix

| Requirement | Release Artifact / File | Verification & Evidence |
|---|---|---|
| Clean reproducible SQL bundle (DDL, migration, seed, views, sanitized grants, execution order) | [`./release/schema.sql`](./release/schema.sql), [`auth_schema.sql`](./release/auth_schema.sql), [`seed.sql`](./release/seed.sql), [`views.sql`](./release/views.sql), [`access_control.sql`](./release/access_control.sql), [`README_EXECUTION_ORDER.md`](./release/README_EXECUTION_ORDER.md) | Clean install into `vetclinic_clean_check`: 6 tables, 3 views, 24 constraints, `vetclinic_app` DDL denied ([`clean_install_verification.txt`](./evidence/clean_install_verification.txt)) |
| Scoped backup/restore accounts & separate empty restore target | [`./release/backup_restore_setup.sql`](./release/backup_restore_setup.sql), [`./release/backup_sanitized.sql`](./release/backup_sanitized.sql) | `vetclinic_backup@localhost` dump of `vetclinic_db` restored to `vetclinic_restore_check` via `vetclinic_restore@localhost` ([`restore_report.md`](./restore_report.md)) |
| Restored row counts, view output, constraints & runtime least-privilege | [`./restore_report.md`](./restore_report.md) | Counts (`4/3/6/6/6/3`), `v_veterinarian_workload`, `ERROR 3819`/`1452`/`1062`/`1142` verified ([`restore_verification.txt`](./evidence/restore_verification.txt)) |
| Packaged application connected to restore target executing main workflow | `webdev2` (`week17`, `target/webdev2-0.0.1-SNAPSHOT.jar`) | Port `8081` JAR → `vetclinic_restore_check`: `/api/health`, login, report, book `#14`, `409` rollback, `200` commit ([`restore_app_workflow.txt`](./evidence/restore_app_workflow.txt)) |
| Clean setup, backup/restore & troubleshooting handoff + 6 UAT scenarios | [`./setup.md`](./setup.md), [`./uat.md`](./uat.md), [`./lecture.md`](./lecture.md) | `DB-UAT-1`..`DB-UAT-6` all **PASS**; zero secrets in repo or JAR |

---

## 2. Draft Week 18 Final Walkthrough Outline

| Section | Planned Duration | Exact Test Data & Commands to Demonstrate |
|---|---|---|
| 1. Problem, Scope & Architecture | 0:00–1:30 | Show 3-tier request path (`Vanilla JS → Spring Boot REST/Security → vetclinic_app → MySQL 26.7.0`), `ddl-auto=none`, and `release/` SQL order |
| 2. ERD, Normalization & Constraints | 1:30–3:00 | Walk through `owner`, `veterinarian`, `pet`, `appointment`, `vaccination_record`, `clinic_user`; show `SHOW CREATE TABLE` (`CHECK`, `FK`, `UK`) |
| 3. Security, Roles & Least Privilege | 3:00–4:30 | Show `SHOW GRANTS FOR 'vetclinic_app'@'localhost'` & `'vetclinic_report'@'localhost'`; demonstrate `ERROR 1142` DDL denial; log in as `clinic_reader`, `owner_carlos`, `clinic_manager` |
| 4. Browser CRUD & Delete Policy | 4:30–6:00 | Create `MochiDemo` (`MC-W18-DEMO-01`), edit (`PUT`), quick `PATCH` age, verify `409` delete protection vs `204` clean delete on `TempDemo` |
| 5. Joined SQL View & Atomic Transaction | 6:00–8:00 | Show `v_veterinarian_workload` parity in SQL & `Clinic Reports`; book urgent appt (`₱750`), trigger duplicate-vaccine `409` rollback, then complete with `200` commit (`₱1100`) |
| 6. Clean Setup, Backup & Restore Proof | 8:00–9:30 | Show `vetclinic_restore_check` row counts, view `DEFINER`, and packaged JAR `--spring.profiles.active=release` running against restored DB |

---

## 3. Known Limitations & Change Log

- **Known Limitations:** Simulated consultation billing (no external payment gateway); admin-only `clinic_user` provisioning; MySQL `26.7.0` `--single-transaction` requires `FLUSH_TABLES` or table-locked dump during frozen maintenance window.
- **Change Log (2026-12-06):** Created `infoman1/week17/` release SQL bundle (`release/`), `setup.md`, `restore_report.md`, `uat.md`, `lecture.md`, `checkpoint.md`, sanitized `backup_sanitized.sql`, and executed live clean-install (`vetclinic_clean_check`), backup/restore (`vetclinic_restore_check`), and packaged JAR (`8081` & `8080`) verification.
