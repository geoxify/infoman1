# INFOMAN1 Week 13 — F1: Connected Database Foundation and Views (Checkpoint)

**Course:** Information Management 1 (INFOMAN1)  
**Milestone:** F1 — Connected Database Foundation and Views  
**Student:** Geoff Benedict P. Cariño (`2511028`)  
**INFOMAN1 Folder:** [`week13/`](https://github.com/geoxify/infoman1/tree/main/week13)  
**Linked WEBDEV2 Repository & Branch:** [`https://github.com/geoxify/webdev2/tree/week13`](https://github.com/geoxify/webdev2/tree/week13) (Spring Boot + Vanilla JS root application)

---

## 1. Environment & Versions

| Component | Version / Configuration |
|---|---|
| **MySQL Server** | `26.7.0` (MySQL Community Server - GPL, InnoDB, `utf8mb4_0900_ai_ci`) |
| **Java / JDK** | Java `24.0.2` runtime (`java.version=17` Maven compiler target) |
| **Spring Boot** | `4.1.2` (Spring Data JPA / Hibernate `7.4.13.Final`, `mysql-connector-j`) |
| **Dedicated Project Database** | `vetclinic_db` |
| **Schema Ownership** | `infoman1/week13/schema.sql` owns all DDL, `CHECK` constraints, and views; `spring.jpa.hibernate.ddl-auto=none` in runtime config |

### Configuration Variables (No Secrets Committed)
In `webdev2/src/main/resources/application.properties` (placeholders only; real values live in gitignored `application-local.properties` or OS environment variables):
- `DB_URL` (default `jdbc:mysql://localhost:3306/vetclinic_db`)
- `DB_USERNAME` (default `vetclinic_app`)
- `DB_PASSWORD` (placeholder `your_mysql_password`; local override in `application-local.properties`)
- `SERVER_PORT` (default `8080`)
- `CORS_ALLOWED_ORIGINS` (default `http://localhost:3000,http://localhost:5500`)

---

## 2. Reproducible Setup & Execution Order

Run the SQL scripts strictly in parent-before-child order:

```powershell
# 1. Create schema (tables & constraints in parent-before-child order)
cmd /c 'mysql -u root -p < infoman1\week13\schema.sql'

# 2. Seed deterministic fictional clinic data
cmd /c 'mysql -u root -p < infoman1\week13\seed.sql'

# 3. Create reusable read views
cmd /c 'mysql -u root -p < infoman1\week13\views.sql'
```

*(Optional local least-privilege runtime account setup before Week 15 formalization:)*
```sql
CREATE USER IF NOT EXISTS 'vetclinic_app'@'localhost' IDENTIFIED BY '<LOCAL_PASSWORD>';
GRANT SELECT, INSERT, UPDATE, DELETE ON vetclinic_db.* TO 'vetclinic_app'@'localhost';
```

Run the connected Spring Boot + Vanilla JS application from `webdev2` (`week13` branch):
```powershell
./mvnw.cmd spring-boot:run
# Open http://localhost:8080/ in a browser
```

---

## 3. Requirement → Feature/File → Test/Evidence Matrix

| Req ID | Feature / Database Artifact | Files | Verification & Evidence | Expected vs. Actual Result |
|---|---|---|---|---|
| **REQ-1** | `owner` & `pet` tables + paginated `GET /api/pets` | [`schema.sql`](./schema.sql), `PetController.java`, `PetService.java` | [`evidence/schema_inspection.txt`](./evidence/schema_inspection.txt), [`evidence/app_read_vs_sql.txt`](./evidence/app_read_vs_sql.txt) | Expected: 5 pets on page 1 (`6 total`). Actual: `GET /api/pets?page=0&size=5&sort=id,asc` matches `SELECT * FROM pet` rows 1–5 exactly. |
| **REQ-2** | Pet detail, owner, vaccinations & appointments | `PetController.java`, `OwnerController.java`, `AppointmentController.java` | [`evidence/app_read_vs_sql.txt`](./evidence/app_read_vs_sql.txt) | Expected: Pet #1 (`Bantay`) shows owner Carlos Mendoza, 2 vaccines, 1 appointment (`500.00`). Actual: All JSON endpoints and browser DOM match SQL `vetclinic_db`. |
| **REQ-3** | Owners directory (`owner` 1:N `pet`) | [`seed.sql`](./seed.sql), `OwnerController.java`, `OwnerService.java` | [`evidence/seed_verification.txt`](./evidence/seed_verification.txt), `Week13FrontendApiIntegrationTest` | Expected: 4 owners linked to 6 pets. Actual: Verified in SQL and live Owners Directory tab. |
| **REQ-4** | Veterinarians & appointment schedule | [`schema.sql`](./schema.sql), [`views.sql`](./views.sql), `AppointmentController.java` | [`evidence/seed_verification.txt`](./evidence/seed_verification.txt) | Expected: 3 vets, 6 appointments with `DECIMAL(10,2)` fees. Actual: `v_appointment_schedule` and `/api/appointments` return all 6 rows. |
| **REQ-5** | Enforced `UNIQUE`, `FK`, `CHECK`, `NOT NULL` constraints | [`schema.sql`](./schema.sql) | [`evidence/constraint_rejection_tests.txt`](./evidence/constraint_rejection_tests.txt) | Expected: Invalid inserts rejected in disposable DB `vetclinic_constraint_test`. Actual: All 7 tests rejected (`ERROR 1062`, `ERROR 1452`, `ERROR 3819`, `ERROR 1048`). |
| **REQ-6** | Live SQL views (`v_appointment_schedule`, `v_pet_owner_directory`, `v_veterinarian_workload`) | [`views.sql`](./views.sql) | [`evidence/view_before_after.txt`](./evidence/view_before_after.txt) | Expected: Updating `appointment.id = 5` updates view outputs without recreating views. Actual: Confirmed live change from `650.00`/`SCHEDULED` to `900.00`/`COMPLETED` and `GROUP BY` `WHERE`/`HAVING` filtering. |

---

## 4. Known Defects & Scope Notes

- **Write UI deferred to F2 (Week 14):** The browser portal currently implements **read-only** list, filter, sort, pagination, and detail views; browser forms for Create/Update/Delete and atomic appointment booking are scheduled for Week 14 (F2).
- **Authentication & strict DB privilege audit deferred to F3 (Week 15):** While a dedicated `vetclinic_app` account is used locally without `root`, formal `GRANT`/`REVOKE` verification tests and Spring Security login/role enforcement belong to Week 15.
- **Legacy Week 8–9 lab entities in `webdev2`:** Legacy lab entity classes (`User`, `Student`, `Course`, `Enrollment`) remain in `webdev2` for regression test continuity (`vetclinic_test`), while runtime `vetclinic_db` stays strictly limited to the 5 Veterinary Clinic tables.

---

## 5. Change Log

- **2026-12-06 (F1 Baseline & Schema):** Audited Weeks 3–5 and Weeks 9–11 work; created clean `vetclinic_db` DDL (`schema.sql`), deterministic seed (`seed.sql`), and 3 reusable SQL views (`views.sql`).
- **2026-12-06 (F1 Verification):** Generated schema inspection, before/after view update proof, `WHERE` vs. `HAVING` query proof, 7 disposable-DB constraint rejection tests, and live API-to-SQL verification logs.
