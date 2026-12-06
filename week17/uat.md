# INFOMAN1 Week 17 — F5: Database Handoff & User Acceptance Testing (`uat.md`)

**Tester:** Geoff Benedict P. Cariño (`2511028`)  
**Execution Date:** `2026-12-06`  
**Release Tested:** `infoman1/week17/release/` + `webdev2` branch `week17` (`target/webdev2-0.0.1-SNAPSHOT.jar`, `--spring.profiles.active=release`)  
**Databases Tested:** `vetclinic_clean_check` (clean install), `vetclinic_restore_check` (restore target, port `8081`), `vetclinic_db` (live UAT & restart check, port `8080`)

---

## 1. Executed Acceptance Scenarios (6 Scenarios)

| ID | Category | Steps & Exact Test Data | Actual Observed Outcome | Status | Evidence |
|---|---|---|---|---|---|
| **DB-UAT-1** | Clean install, Create & Read | Installed `release/schema.sql`, `auth_schema.sql`, `seed.sql`, `views.sql` into empty `vetclinic_clean_check`; launched packaged JAR on `vetclinic_db`, created Pet `#13` (`MC-W17-REL-01`, `MochiRel`, `Cat`, `Scottish Fold`, age `2`, owner `#1`) | Clean install built all 6 tables, 3 views, 24 constraints, and 6 seeded pets; UI/API created `#13` (`201 Created`) and read it back in list/detail | **PASS** | [`clean_install_verification.txt`](./evidence/clean_install_verification.txt), [`release_jar_uat.txt`](../../webdev2/docs/week17/evidence/release_jar_uat.txt) |
| **DB-UAT-2** | Update & Restart Persistence | Edited Pet `#13` via `PUT /api/pets/13` to `MochiRel Updated` (`age = 3`), stopped JVM, restarted packaged JAR (`PID 18232`), re-queried `/api/pets/13` | `PUT` returned `200 OK`; after full JAR process restart, Pet `#13`, Appointments `#14`/`#15`, and Vaccination `FVRCP Booster` persisted intact | **PASS** | [`release_jar_uat.txt`](../../webdev2/docs/week17/evidence/release_jar_uat.txt) |
| **DB-UAT-3** | Deliberate Delete-Policy Behavior | Attempted `DELETE /api/pets/13` (has appointments `#14`/`#15`), then created and deleted Pet `#14` (`MC-W17-DEL-01`, `TempDelRel`, 0 appointments) | Pet `#13` rejected with `409 Conflict` (`fk_appointment_pet` protection); Pet `#14` deleted cleanly with `204 No Content` | **PASS** | [`release_jar_uat.txt`](../../webdev2/docs/week17/evidence/release_jar_uat.txt) |
| **DB-UAT-4** | Joined SQL View / Report | Opened `Clinic Reports` (`v_veterinarian_workload` parity) before and after booking/completing/failing visits for `Dr. Roberto Cruz` | Initial `₱950.00` (`2` appts) updated accurately to `₱2800.00` (`4` appts, `1` scheduled) after `#14` (`₱1100.00`) and `#15` (`₱750.00`); `CANCELLED` excluded | **PASS** | [`restore_verification.txt`](./evidence/restore_verification.txt) |
| **DB-UAT-5** | Atomic Workflow & Rollback | Booked `#14` (`₱750.00`), completed with `FVRCP Booster` (`2026-12-30`) → `₱1100.00`; booked `#15` (`₱750.00`), retried duplicate `FVRCP Booster` (`2026-12-30`); also tested on `vetclinic_restore_check` (`#14`) | Valid commit updated both `appointment` and `vaccination_record`; duplicate vaccine threw `409 Conflict` (`uk_pet_vaccine_date`) and rolled back `appointment` to `SCHEDULED` / `₱750.00` | **PASS** | [`restore_app_workflow.txt`](./evidence/restore_app_workflow.txt) |
| **DB-UAT-6** | Least Privilege Active Post-Restore | Tested `vetclinic_app@localhost` `CREATE TABLE` + invalid `CHECK`/`FK`/`UNIQUE` inserts on `vetclinic_restore_check` and ran packaged JAR on port `8081` | `CREATE TABLE` denied (`ERROR 1142`); `CHECK`/`FK`/`UNIQUE` enforced (`ERROR 3819`, `1452`, `1062`); JAR on `8081` passed `/api/health` and workflow | **PASS** | [`restore_verification.txt`](./evidence/restore_verification.txt), [`restore_app_workflow.txt`](./evidence/restore_app_workflow.txt) |

---

## 2. Fixes Applied During F5 Rehearsal

1. **Excluded `application-local.properties` from Packaged JAR (`pom.xml`):** Discovered `target/classes` previously bundled `application-local.properties` into the executable JAR, which would override environment variables when targeting `vetclinic_restore_check`. Configured `maven-jar-plugin` `<excludes>` so the JAR contains zero secrets.
2. **Port-Agnostic Same-Origin `config.js`:** Replaced hardcoded `window.location.port === "8080"` check so running the packaged JAR on `8081` (restore verification) or behind TLS (`80`/`443`) uses same-origin `""`.
3. **Portable View `DEFINER` & Dump Flags (`release/views.sql`, `restore_report.md`):** Removed hardcoded `DEFINER='root'@'localhost'` from release views and documented `--set-gtid-purged=OFF --skip-add-locks` and `FLUSH_TABLES` behavior on MySQL `26.7.0`.

---

## 3. Remaining Known Limitations

- **Simulated Billing Fees:** Consultation fees (`DECIMAL(10,2)`) are calculated and stored in MySQL without an external payment gateway integration.
- **No Self-Service User Registration:** `clinic_user` accounts are provisioned locally by an administrator (`ClinicUserSeeder` opt-in or SQL BCrypt insert) rather than via public registration.
- **MySQL 26.7.0 `--single-transaction` Privilege Note:** Backup accounts without `FLUSH_TABLES` must either be granted `FLUSH_TABLES` by the maintainer or run table-locked dumps during a frozen maintenance window.
