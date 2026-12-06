# INFOMAN1 Week 16 — F4: Verified Database Integration (Checkpoint)

**Course:** Information Management 1 (`INFOMAN1`)  
**Milestone:** F4 — Verified Database Integration (Week 16)  
**Student:** Geoff Benedict P. Cariño (`2511028`)  
**INFOMAN1 Folder:** [`https://github.com/geoxify/infoman1/tree/main/week16`](https://github.com/geoxify/infoman1/tree/main/week16)  
**Linked WEBDEV2 Repository & Branch:** [`https://github.com/geoxify/webdev2/tree/week16`](https://github.com/geoxify/webdev2/tree/week16) (Spring Boot + Vanilla JS root application)

---

## 1. Environment, Accounts & Prerequisite Execution Order

- **MySQL Version:** `MySQL Community Server 26.7.0` (`Win64 on x86_64`, InnoDB engine, `utf8mb4_0900_ai_ci`)
- **Runtime Account:** `'vetclinic_app'@'localhost'` (DML-only on `vetclinic_db` & `vetclinic_priv_test`; `ALL PRIVILEGES` restricted to disposable `vetclinic_test`)
- **Reporting Account:** `'vetclinic_report'@'localhost'` (`SELECT` only on `v_appointment_schedule`, `v_pet_owner_directory`, `v_veterinarian_workload`)
- **Prerequisite Execution Order:**
  1. `vetclinic_db` baseline: [`../week13/schema.sql`](../week13/schema.sql) → [`../week13/seed.sql`](../week13/seed.sql) → [`../week13/views.sql`](../week13/views.sql) → [`../week15/auth_schema.sql`](../week15/auth_schema.sql) → sanitized [`../week15/access_control.sql`](../week15/access_control.sql).
  2. Disposable test DB sync: [`./test_schema_sync.sql`](./test_schema_sync.sql) (adds all 12 `CHECK` constraints & 3 views to `vetclinic_test`).
  3. Verification suite: `mysql --table --force -u vetclinic_app < verification.sql` (executes solely on `vetclinic_test` using synthetic `MC-W16-SQL-%` records and cleans up afterwards).

---

## 2. Feature-Complete Requirement Checklist

| Scoped Requirement | Status | Verification & Evidence |
|---|---|---|
| 3+ related domain tables (`owner`, `veterinarian`, `pet`, `appointment`, `vaccination_record`) + `clinic_user` | **Complete** | `vetclinic_db` & `vetclinic_test` constraints verified ([`test_schema_sync.txt`](./evidence/test_schema_sync.txt)) |
| Full CRUD on two principal resources (`Pet` & `Owner`) + reference reads (`Veterinarian`) | **Complete** | `DB-T01..T04` ([`verification_output.txt`](./evidence/verification_output.txt)) & `webdev2` UAT-3/5/6/8 |
| Join-based SQL views (`v_appointment_schedule`, `v_pet_owner_directory`, `v_veterinarian_workload`) verified by hand | **Complete** | `DB-T08` ([`verification_output.txt`](./evidence/verification_output.txt)) & `vetclinic_db` baseline check |
| Atomic 2-table workflow (`appointment` + `vaccination_record`) commit & post-write rollback | **Complete** | `DB-T09`, `DB-T10` ([`verification_output.txt`](./evidence/verification_output.txt)) & `Week16MysqlTransactionBoundaryTest` |
| Least-privilege MySQL accounts (`vetclinic_app` DDL denial, `vetclinic_report` base-table denial & `REVOKE`/restore) | **Complete** | `DB-T11` ([`privilege_denial_and_explain.txt`](./evidence/privilege_denial_and_explain.txt)), `DB-T12` ([`../week15/evidence/report_revoke_restore.txt`](../week15/evidence/report_revoke_restore.txt)) |
| 12+ test matrix cases, 2+ fixed defects, `EXPLAIN` query plan & index tradeoff | **Complete** | [`test_matrix.md`](./test_matrix.md), [`defects.md`](./defects.md), [`lecture.md`](./lecture.md) |

---

## 3. Remaining Limitations & Known Risks

- **`vetclinic_test` Hibernate `ddl-auto=update` vs. Legacy Lab Entities:** `vetclinic_test` retains legacy Week 8–9 lab tables (`app_users`, `courses`, `departments`, `employees`, `enrollment`, `students`, `user_profiles`) so all 65 Maven tests remain green; production `vetclinic_db` runs strictly with `spring.jpa.hibernate.ddl-auto=none` and contains only the 6 clinic tables + 3 views.
- **No Secrets Committed:** All SQL scripts and evidence files exclude real passwords and session cookies (`MYSQL_PWD` used transiently outside Git).

---

## 4. Change Log

- **2026-12-06 (F4 Test Schema Sync & Verification SQL):** Created [`test_schema_sync.sql`](./test_schema_sync.sql) and [`verification.sql`](./verification.sql) covering CRUD, `CHECK`/`UNIQUE`/`FK` rejections, hand-verified view aggregation with zero-child edge case, post-write transaction rollback, empty results, and `EXPLAIN`.
- **2026-12-06 (F4 Evidence & Diagnosis):** Captured [`verification_output.txt`](./evidence/verification_output.txt), [`test_schema_sync.txt`](./evidence/test_schema_sync.txt), and [`privilege_denial_and_explain.txt`](./evidence/privilege_denial_and_explain.txt); documented 3 fixed cross-layer defects in [`defects.md`](./defects.md), 13 test cases in [`test_matrix.md`](./test_matrix.md), and analysis in [`lecture.md`](./lecture.md).
