# INFOMAN1 Week 18 — Final Examination Submission (`submission.md`)

**Course:** Information Management 1 (`INFOMAN1`)  
**Assessment:** Week 18 Final Examination — Complete Project and Recorded Defense  
**Student:** Geoff Benedict P. Cariño (`2511028`) — Individual Submission  
**INFOMAN1 Repository & Final Folder:** [`https://github.com/geoxify/infoman1/tree/main/week18`](https://github.com/geoxify/infoman1/tree/main/week18)  
**Linked WEBDEV2 Repository & Final Branch:** [`https://github.com/geoxify/webdev2/tree/finals`](https://github.com/geoxify/webdev2/tree/finals) (Application root `/`)

---

## 1. Unlisted YouTube Walkthrough & Combined Timestamp Index

- **Unlisted YouTube Video URL:** [https://youtu.be/ZN1kw8q1MbE](https://youtu.be/ZN1kw8q1MbE)  
- **Recording Scope:** Combined narrated screen walkthrough covering both **INFOMAN1 (`week18/`)** and **WEBDEV2 (`finals`)**, with signed-out/incognito playback verified before submission.

| Chapter | Target Timestamp | Course Focus | Demonstrated Content & Evidence |
|---|---|---|---|
| **1. Identity, Topology & Clean Setup** | `00:00 – 01:30` | INFOMAN1 + WEBDEV2 | Problem scope, solo authorship, `infoman1/week18/release/` execution order, `webdev2` `finals` branch, `application-release.properties`, `GET /api/health` |
| **2. Relational Design, ERD & Normalization** | `01:30 – 03:00` | INFOMAN1 | 5 domain tables + `clinic_user`, PK/FK cardinalities, functional dependencies, 3NF anomaly prevention, `ON DELETE RESTRICT` vs `CASCADE` |
| **3. Full-Stack Architecture & Code Trace** | `03:00 – 04:30` | WEBDEV2 | Request trace across `app.js` → `PetController` / DTOs → `PetService` (`@Transactional`) → `PetRepository` / MySQL → `GlobalExceptionHandler` |
| **4. Running Application CRUD, Validation & Delete Policy** | `04:30 – 06:30` | INFOMAN1 + WEBDEV2 | Sign in (`clinic_manager`), Pets & Owners CRUD (`MochiDemo` / `MC-W18-DEMO-01`), reload & MySQL row inspection, duplicate/invalid input rejection, `409` delete protection vs `204` clean delete on `TempDemo` |
| **5. Access Control, Roles, CSRF & MySQL Least Privilege** | `06:30 – 08:30` | INFOMAN1 + WEBDEV2 | `vetclinic_app` (`ERROR 1142` DDL denial on `vetclinic_priv_test`), `vetclinic_report` (`SELECT` on views only, denied base-table `SELECT`/view `UPDATE`, `REVOKE`/restore), plus Spring Security `401`, CSRF `403`, `clinic_reader`, `owner_carlos`, and `logout` |
| **6. Joined SQL View, Atomic Workflow & Savepoint Proof** | `08:30 – 10:45` | INFOMAN1 + WEBDEV2 | `v_veterinarian_workload` SQL definition & live base-table reflection; urgent visit booking (`+₱250`), post-write duplicate-vaccine `409` rollback (`SCHEDULED` unchanged), valid completion (`COMPLETED` `+₱350`), `FOR UPDATE` concurrency control, and `transactions_and_savepoint.sql` (`SAVEPOINT` partial vs full `ROLLBACK`) |
| **7. Verification, Defect Diagnosis, Restore & Defense** | `10:45 – 12:30` | INFOMAN1 + WEBDEV2 | SQL & Maven test matrix, defect diagnoses (`ddl-auto=update`, `DEF-1` / `DEF-2`, JAR config & `DEFINER`), `vetclinic_restore_check` restore verification + running packaged JAR (`8081`), individual technical explanation & known limitations |

---

## 2. Week 18 Deliverables Index (`infoman1/week18/`)

| Deliverable | File Path |
|---|---|
| Release SQL Bundle (Schema, Auth Migration, Seed, Views, Access Control, Backup/Restore, Savepoint & Verification Scripts, Config Examples) | [`./release/`](./release/) ([`README_EXECUTION_ORDER.md`](./release/README_EXECUTION_ORDER.md)) |
| Final Setup, Run, Backup & Safe Restore Guide | [`./setup.md`](./setup.md) |
| Final Design, Normalization, View, ACID & Privilege Defense | [`./lecture.md`](./lecture.md) |
| Final Executed Test & Restore Matrix + Evidence | [`./test_matrix.md`](./test_matrix.md) \| [`./evidence/`](./evidence/) |
| Release-Readiness Audit (Ongoing Assessment 6) | [`./readiness.md`](./readiness.md) |
| Combined Walkthrough Recording Script | [`./walkthrough_script.md`](./walkthrough_script.md) |

---

## 3. Contributor Declaration & Known Limitations

- **Contributor:** Geoff Benedict P. Cariño (`2511028`, `geoxify`) — solo author; no group members.
- **Known Limitations:**
  - **Simulated Clinic Billing:** Consultation fees (`DECIMAL(10,2)`) are clinic billing records stored in MySQL without external payment-gateway integration.
  - **Admin-Only Account Provisioning:** `clinic_user` accounts are provisioned locally by an administrator (`ClinicUserSeeder` opt-in or SQL BCrypt insert) rather than via public self-registration.
  - **MySQL `26.7.0` `mysqldump` `--single-transaction` Note:** Because `mysqldump --single-transaction` invokes `FLUSH LOCAL TABLES` (`ERROR 1227` without `FLUSH_TABLES`), backups under the minimally privileged `vetclinic_backup` identity run during a frozen DDL window with table locking (`--no-tablespaces --set-gtid-purged=OFF --skip-add-locks`) unless the maintainer grants `FLUSH_TABLES`.
