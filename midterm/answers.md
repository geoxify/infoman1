# INFOMAN1 — Midterm Practical Assessment: Answer Document

**Name:** Geoff Benedict P. Cariño  
**Student ID:** 2511028  
**Repository URL:** https://github.com/geoxify/infoman1  
**Date Submitted:** December 9, 2026

---

## Task 1: Normalization Audit & 3NF Decomposition

### Approach
To audit `eventhub_midterm.event_booking_flat`, I loaded [eventhub_seed.sql](eventhub_seed.sql) into MySQL (`26.7.0`) and inspected both the `DESCRIBE event_booking_flat` schema and all 7 seeded rows. I identified the composite primary key `(booking_id, session_code)`, isolated multi-valued attributes violating 1NF (`speaker_list`), mapped every functional dependency across the remaining attributes, and decomposed the relation bottom-up through 1NF, 2NF, and 3NF. Special care was taken to separate `events` from `bookings` and to recognize that `session_code` alone (for example `'SESS-A1'`, which appears in both `booking_id = 101` and `booking_id = 103` with different ticket categories, prices, and speaker lineups) only identifies a session within a specific booking.

### 1. Data Anomalies in `event_booking_flat`

- **Update Anomaly:**  
  Descriptive details for venues and organizers are duplicated across every session booking row. For example, `'V-METRO'` (`Metro Tech Auditorium`, `'Quezon City'`, capacity `300`) appears identically in **3 rows**: `(101, 'SESS-A1')`, `(101, 'SESS-A2')`, and `(103, 'SESS-A1')`. Likewise, organizer `2` (`Green Earth Initiative`, `contact@greenearth.org`) is repeated across `102` and `104`, and organizer `4` (`Digital Health Alliance`, `care@digitalhealth.ph`) is repeated across `105` and `106`. If `'V-METRO'` expands its capacity from `300` to `350`, every matching row must be updated; missing even one row leaves conflicting capacities for the same venue.

- **Insertion Anomaly:**  
  Because the primary key is `PRIMARY KEY (booking_id, session_code)` with `NOT NULL` constraints on booking, event, organizer, and venue columns, EventHub cannot register a new partner venue (such as `'V-CAMPUS'`, `'University Amphitheater'`, `'Quezon City'`, capacity `500`), a new organizer, or a standalone speaker until an actual booking and session exist for them. Registering an unbooked venue in the flat table would require fabricating dummy `booking_id`, `session_code`, `event_title`, and `organizer_id` values.

- **Deletion Anomaly:**  
  Deleting a booking row destroys the only stored record of independent entities attached to it. For example, deleting `(103, 'SESS-A1')` completely erases organizer `3` (`Innovate Campus Lab`, `lead@innovatecampus.edu`), event `'AI & Cloud Infrastructure'`, and speaker `Ms. Lim` from the database. Similarly, deleting `(105, 'SESS-D1')` and `(106, 'SESS-D2')` erases `'V-PARK'` (`Greenfield Innovation Center`, `'Pasig'`, `80`), organizer `4` (`Digital Health Alliance`), and speakers `Dr. Aquino` and `Engr. Tan`.

### 2. Functional Dependencies
- **Multi-valued / Non-atomic Dependency (1NF violation):**
  - `(booking_id, session_code) ->> speaker` (stored as comma-separated `speaker_list`; many-to-many between session bookings and speakers)
- **Full Functional Dependencies on Composite Key `(booking_id, session_code)`:**
  - `(booking_id, session_code) -> ticket_category, ticket_price, tickets_booked`
- **Partial Functional Dependencies (depend only on `booking_id`):**
  - `booking_id -> booking_date, event_title, organizer_id, venue_code`
- **Transitive Functional Dependencies (via non-key determinants):**
  - `booking_id -> organizer_id -> organizer_name, organizer_email` (with candidate key `organizer_email -> organizer_id, organizer_name`)
  - `booking_id -> venue_code -> venue_name, venue_city, venue_capacity`
- **Speaker Entity Dependency:**
  - `speaker_id -> speaker_name`

### 3. Normalization Progression

- **First Normal Form (1NF)** (include how speakers become atomic rows):  
  To eliminate the multi-valued `speaker_list` column (e.g., `'Dr. Perez, Engr. Cruz'`), I split each speaker name into atomic rows in a dedicated `speakers` table (`speaker_id`, `speaker_name`) and modeled the many-to-many association between booked sessions and speakers via the `session_speakers` junction table (`session_booking_id`, `speaker_id`). Each row in the 1NF session table receives a unique row identity (`session_booking_id` with unique natural key `(booking_id, session_code)`), ensuring every column holds a single atomic value:
  - `booking_sessions_1nf(<u>session_booking_id</u>, booking_id, session_code, booking_date, organizer_id, organizer_name, organizer_email, event_title, venue_code, venue_name, venue_city, venue_capacity, ticket_category, ticket_price, tickets_booked)`
  - `speakers(<u>speaker_id</u>, speaker_name)`
  - `session_speakers(<u>session_booking_id</u> [FK], <u>speaker_id</u> [FK])`

- **Second Normal Form (2NF):**  
  Although `booking_sessions_1nf` is atomic, `booking_date`, `event_title`, `organizer_id`, `organizer_name`, `organizer_email`, `venue_code`, `venue_name`, `venue_city`, and `venue_capacity` depend only on `booking_id` (a partial dependency relative to the composite key `(booking_id, session_code)`). Removing those partial dependencies yields:
  - `bookings_2nf(<u>booking_id</u>, booking_date, event_title, organizer_id, organizer_name, organizer_email, venue_code, venue_name, venue_city, venue_capacity)`
  - `booking_sessions(<u>session_booking_id</u>, booking_id [FK], session_code, ticket_category, ticket_price, tickets_booked)`
  - `speakers(<u>speaker_id</u>, speaker_name)`
  - `session_speakers(<u>session_booking_id</u> [FK], <u>speaker_id</u> [FK])`

- **Third Normal Form (3NF):**  
  In `bookings_2nf`, `organizer_name` and `organizer_email` depend transitively on `booking_id` via `organizer_id`, and `venue_name`, `venue_city`, and `venue_capacity` depend transitively on `booking_id` via `venue_code`. I decomposed those transitive dependencies into `organizers` and `venues`, and separated `events` (`event_id`, `event_title`, `organizer_id`, `venue_code`) from `bookings` (`booking_id`, `event_id`, `booking_date`, `booking_status`) so event metadata and booking transactions are cleanly independent and every non-key attribute depends only on its table's primary key ("the key, the whole key, and nothing but the key").

### 4. Final Relational Schema Notation

```text
organizers(<u>organizer_id</u>, organizer_name, organizer_email)
venues(<u>venue_code</u>, venue_name, venue_city, venue_capacity)
events(<u>event_id</u>, event_title, organizer_id [FK], venue_code [FK])
bookings(<u>booking_id</u>, event_id [FK], booking_date, booking_status)
booking_sessions(<u>session_booking_id</u>, booking_id [FK], session_code, ticket_category, ticket_price, tickets_booked)
speakers(<u>speaker_id</u>, speaker_name)
session_speakers(<u>session_booking_id</u> [FK], <u>speaker_id</u> [FK])
```

### Evidence
Seed rows in `eventhub_midterm.event_booking_flat` directly confirming the anomalies and dependencies:
- **Update anomaly & `V-METRO` repetition:** Rows `(101, 'SESS-A1')`, `(101, 'SESS-A2')`, and `(103, 'SESS-A1')` all repeat `'Metro Tech Auditorium'`, `'Quezon City'`, `300`.
- **Same `session_code` across different bookings:** `'SESS-A1'` appears in `101` (`Standard`, `500.00`, `'Dr. Perez, Engr. Cruz'`) and in `103` (`Student`, `250.00`, `'Dr. Perez, Ms. Lim'`), proving session price, category, and speakers depend on `(booking_id, session_code)` rather than `session_code` alone.
- **Deletion anomaly on unique organizer/event:** Row `(103, 'SESS-A1')` is the sole record containing `organizer_id = 3` (`Innovate Campus Lab`), `'AI & Cloud Infrastructure'`, and speaker `Ms. Lim`.
- **Multi-valued speaker overlap ($M:N$):** `Dr. Perez` appears in `(101, 'SESS-A1')` and `(103, 'SESS-A1')`; `Engr. Cruz` appears in `(101, 'SESS-A1')` and `(101, 'SESS-A2')`; `Prof. Santos` appears in `(102, 'SESS-B1')` and `(104, 'SESS-C1')`; `Dr. Aquino` appears in `(105, 'SESS-D1')` and `(106, 'SESS-D2')`.

### Reflection
Why does the many-to-many relationship between sessions and speakers require a junction table instead of another column?
Adding fixed columns such as `speaker_1`, `speaker_2`, `speaker_3` creates repeating groups (still violating 1NF), wastes space with `NULL`s for single-speaker sessions, imposes an artificial limit on how many speakers a session can host, and makes querying all sessions for a given speaker require awkward `OR` conditions across multiple columns. Storing a comma-separated string (`speaker_list`) breaks atomicity and prevents foreign-key referential integrity. A junction table (`session_speakers`) stores one atomic `(session_booking_id, speaker_id)` pair per row, supports unlimited speakers per session and unlimited sessions per speaker, and enforces referential integrity with foreign keys on both sides.

---

## Task 2: DDL Implementation with Constraints

### Approach
<!-- Explain your data type choices and constraint definitions (PRIMARY KEY, FOREIGN KEY, NOT NULL, UNIQUE, DEFAULT, CHECK) -->



### Code / Query Used
<!-- Paste or summarize your DDL (full script is in task2_schema_ddl.sql) -->

```sql
```

### Evidence: Table Verification (SHOW TABLES / DESCRIBE)
<!-- Paste the verification output of your tables -->

```sql
```

### Reflection
Which table in your schema needed a composite primary key, and why?



---

## Task 3: Data Migration & Safe DML Operations

### Approach
<!-- Explain how you moved data from event_booking_flat into your 3NF tables without data loss, including how speaker names were split -->



### Code / Query Used
<!-- Paste or summarize your migration INSERT statements and the V-CAMPUS insert (full script is in task3_dml_operations.sql) -->

```sql
```

### Safe Change Loop: 10% Ticket Price Increase
<!-- Document each of the 4 steps of the Safe Change Loop -->

- **Step 1 (Preview Rows):**
  ```sql
  ```
- **Step 2 (Confirm Target Count):**
  
- **Step 3 (Execute UPDATE):**
  ```sql
  ```
- **Step 4 (Verify Changes):**
  ```sql
  ```

### Safe Change Loop: DELETE of `V-TEMP`
- **Step 1 (Preview Rows):**
  ```sql
  ```
- **Step 2 (Confirm Target Count):**
  
- **Step 3 (Execute DELETE):**
  ```sql
  ```
- **Step 4 (Verify Changes):**
  ```sql
  ```

### Evidence: Constraint Protection Verification
<!-- Show the query attempting to insert invalid data (negative ticket price) and the MySQL error response -->

- **Invalid SQL Statement:**
  ```sql
  ```
- **MySQL Error Message Received:**
  ```
  ```

### Reflection
Why is the `DELETE` targeted by primary key rather than by venue name?



---

## Task 4: Filtering, Functions & Aggregate Analytics

### Approach
<!-- Explain how you chose filters, wildcards, and grouping columns -->



### Query 1: Compound Logical Filtering with Precedence
**SQL Query:**
```sql
```
**Output:**
```
```

### Query 2: Scalar String & Date Functions
**SQL Query:**
```sql
```
**Output:**
```
```

### Query 3: Pattern Matching with LIKE Wildcards
**SQL Query:**
```sql
```
**Output:**
```
```

### Query 4: GROUP BY and HAVING Summary
**SQL Query:**
```sql
```
**Output:**
```
```

### Reflection
Why does Query 4 filter with `HAVING` instead of `WHERE`?



---

## Task 5: Multi-Table Joins & Outer Join Diagnostics

### Approach
<!-- Explain which tables you joined, in what order, and which keys you joined on -->



### 1. Multi-Table INNER JOIN
**SQL Query:**
```sql
```
**Output:**
```
```

### 2. Finding Unbooked Venues (LEFT JOIN ... IS NULL)
**SQL Query:**
```sql
```
**Output:**
```
```

### 3. The "Silent Inner Join" Trap Comparison
- **Version A (Flawed WHERE filter):**
  ```sql
  ```
  *Result / Behavior:*
  
- **Version B (Correct ON condition):**
  ```sql
  ```
  *Result / Behavior:*
  
- **Technical Explanation:**
  <!-- Why does moving the filter from ON to WHERE strip preserved NULL rows in an outer join? -->
  

### Reflection
Why is `= NULL` the wrong way to find unbooked venues, and what is the correct test?



---

## Task 6: Schema Evolution & Cross-Week Synthesis

### Approach
<!-- Explain how you added venue_status and why you chose the CHECK values -->



### 1. ALTER TABLE Statement & Status Constraint
```sql
```

### 2. Targeted Primary-Key UPDATE
```sql
```

### 3. Constraint Test (invalid status)
- **Invalid SQL Statement:**
  ```sql
  ```
- **MySQL Error Message Received:**
  ```
  ```

### 4. Integrated Synthesis Report Query
**SQL Query:**
```sql
```
**Output:**
```
```

### Reflection
Why does adding `NOT NULL DEFAULT 'ACTIVE'` succeed on a table that already holds rows?



---

## Task 7: Self-Review & Reflection

### Self-Audit Checklist
- [ ] All three anomalies (update, insert, delete) clearly explained with examples
- [ ] Schema systematically normalized from flat table $\rightarrow$ 1NF $\rightarrow$ 2NF $\rightarrow$ 3NF
- [ ] Speakers modeled with a junction table
- [ ] All primary keys underlined and foreign keys marked in schema notation
- [ ] DDL created with `NOT NULL`, `UNIQUE`, `DEFAULT`, and `CHECK` constraints
- [ ] 4-step Safe Change Loop followed for the `UPDATE` and the `DELETE`
- [ ] Invalid insert correctly triggered and documented MySQL constraint error
- [ ] Query 1 properly uses parentheses for `AND` / `OR` operator precedence
- [ ] Query 4 properly uses `HAVING` instead of `WHERE` for aggregate filter
- [ ] Outer join missing-record query uses `IS NULL` check
- [ ] Silent inner join trap clearly explained with both query variations
- [ ] `ALTER TABLE` successfully executed and invalid status rejected
- [ ] Integrated synthesis report combines joins, aggregation, grouping, and ordering

### Concluding Reflection
1. What was the most significant challenge when decomposing the unnormalized flat table into 3NF, and how did separating entities improve data integrity?
   
   

2. What are the practical performance tradeoffs between keeping a single flat table versus querying multiple normalized tables using `JOIN`s in a high-traffic production environment?
