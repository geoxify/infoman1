# INFOMAN1 Week 17 — F5: Release Architecture, Backup Consistency & Portability Analysis (`lecture.md`)

## 1. Release Architecture & Data Ownership

The veterinary clinic system uses a strict three-tier architecture where database schema ownership and application runtime execution are cleanly separated:

```text
Browser (Vanilla HTML/CSS/JS served same-origin by Spring Boot)
   │  HTTPS/HTTP + HttpOnly JSESSIONID + X-CSRF-TOKEN
   ▼
Spring Boot REST API (webdev2-0.0.1-SNAPSHOT.jar, --spring.profiles.active=release)
   │  Spring Data JPA / HikariCP (spring.jpa.hibernate.ddl-auto=none)
   │  Runtime Identity: 'vetclinic_app'@'localhost' (SELECT, INSERT, UPDATE, DELETE only)
   ▼
MySQL 26.7.0 InnoDB Schema (vetclinic_db / vetclinic_restore_check)
   ├── Owned by Schema Maintainer (release/schema.sql, auth_schema.sql, views.sql)
   └── Read-Only Reporting Identity: 'vetclinic_report'@'localhost' (SELECT on 3 views only)
```

Because `spring.jpa.hibernate.ddl-auto=none` is enforced in both `application.properties` and `application-release.properties`, Hibernate validates object mappings at runtime without ever requiring `CREATE`, `ALTER`, or `DROP` grants. All business invariants (`chk_pet_age`, `chk_appointment_status`, `uk_pet_microchip`, `uk_pet_vaccine_date`, `fk_pet_owner ON DELETE RESTRICT`) remain enforced by MySQL regardless of which client connects.

---

## 2. Backup Consistency & Restore Strategy

Logical backups via `mysqldump` serialize table DDL and row `INSERT` statements into a portable SQL script. Two consistency principles govern the rehearsal:

1. **Snapshot Consistency (`--single-transaction` vs. `FLUSH_TABLES` and Concurrent DDL):** On InnoDB tables, `--single-transaction` begins a `REPEATABLE READ` transaction so MVCC provides a consistent point-in-time snapshot across related tables (`owner`, `pet`, `appointment`, `vaccination_record`) without blocking reads. However, our MySQL `26.7.0` rehearsal proved that `mysqldump --single-transaction` issues `FLUSH /*!40101 LOCAL */ TABLES` first, failing with `ERROR 1227` unless the backup identity holds `FLUSH_TABLES` (or `RELOAD`). Freezing DDL/schema changes during the backup window is also essential because MySQL DDL commits implicitly and can invalidate an open snapshot (`ER_TABLE_DEF_CHANGED`). When `FLUSH_TABLES` is intentionally withheld from a minimally privileged backup account, running a table-locked dump (`LOCK TABLES`) during a brief frozen maintenance window guarantees multi-table consistency.
2. **Source/Target Safety & Dump Scope Limits:** Restoring into a brand-new empty target (`vetclinic_restore_check`) rather than `vetclinic_db` guarantees the working database is never overwritten by an untested or partially failed import. Single-database dumps omit `--databases` / `CREATE DATABASE` / `USE` headers so the target schema name is chosen at restore time (`mysql vetclinic_restore_check < backup.sql`), and omit `mysql.*` system tables — meaning account grants (`vetclinic_app`, `vetclinic_report`) are never carried by the dump and must be re-applied from the sanitized [`./release/access_control.sql`](./release/access_control.sql) template.

---

## 3. Portability & Security Decisions

- **View `DEFINER` Portability (`SQL SECURITY DEFINER` without Hardcoded `root`):** In Week 15, views created as `root@localhost` recorded `DEFINER='root'@'localhost' SQL SECURITY DEFINER`. During Week 17's restore rehearsal, importing that raw dump as `'vetclinic_restore'@'localhost'` failed (`ERROR 1227`) because a least-privilege restore account lacks `SUPER` / `SET_ANY_DEFINER`. Stripping the hardcoded `DEFINER` in [`./release/views.sql`](./release/views.sql) (and during dump sanitization before restore) lets the authorized target schema owner (`vetclinic_restore@localhost`) become the view `DEFINER` while keeping `SQL SECURITY DEFINER` intact — preserving `'vetclinic_report'@'localhost'`'s ability to query the 3 views with zero base-table `SELECT` privileges.
- **Secret Hygiene in Build & SQL Artifacts:** `pom.xml` explicitly excludes `application-local.properties` and `.env*` from `target/webdev2-0.0.1-SNAPSHOT.jar`, runtime credentials enter strictly via environment variables (`DB_URL`, `DB_USERNAME`, `DB_PASSWORD`), and [`./release/backup_sanitized.sql`](./release/backup_sanitized.sql) redacts `clinic_user` BCrypt hashes.

---

## 4. Analysis of Rehearsal Finding

During the restore rehearsal against `vetclinic_restore_check`, two interacting issues surfaced:
1. `mysqldump` against a GTID-enabled MySQL `26.7.0` server emitted `SET @@GLOBAL.GTID_PURGED` warnings/statements and `LOCK TABLES` statements, plus `DEFINER='root'@'localhost'` on views — all three of which require elevated privileges (`SYSTEM_VARIABLES_ADMIN`, `LOCK TABLES`, `SET_ANY_DEFINER`) that a scoped restore user should not need globally. Adding `--set-gtid-purged=OFF --skip-add-locks` and stripping `DEFINER='root'@'localhost'` allowed a clean, zero-`root` restore into `vetclinic_restore_check`.
2. Simultaneously, inspecting `target/classes` revealed that `application-local.properties` had previously been packaged inside the Spring Boot JAR, which would have silently forced the port `8081` restore-verification JAR back onto `vetclinic_db` instead of `vetclinic_restore_check`. Excluding `application-local.properties` in `pom.xml` resolved both secret leakage and target-override risk.
