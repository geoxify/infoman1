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
To implement the 3NF schema in `eventhub_midterm` ([task2_schema_ddl.sql](task2_schema_ddl.sql)), I created the 7 normalized tables in dependency order (parent entities `organizers`, `venues`, and `speakers` first, followed by `events`, `bookings`, `booking_sessions`, and the `session_speakers` junction table) using `InnoDB`:
- **Data Types:** Used `INT` for numeric identifiers and quantities (`organizer_id`, `venue_capacity`, `event_id`, `booking_id`, `session_booking_id`, `tickets_booked`, `speaker_id`), `VARCHAR` with domain-appropriate lengths (`venue_code`, `session_code`, names, emails, cities, categories, status), `DATE` for `booking_date`, and exact fixed-point `DECIMAL(8,2)` for `ticket_price` to avoid floating-point rounding drift.
- **Primary & Foreign Keys:** Enforced entity and referential integrity with `PRIMARY KEY` and named `FOREIGN KEY` constraints (`ON UPDATE CASCADE ON DELETE RESTRICT` on business entities, and `ON DELETE CASCADE` on `session_speakers -> booking_sessions`). `session_speakers` uses the composite primary key `(session_booking_id, speaker_id)` over two foreign keys.
- **Guardrails:** Applied `NOT NULL` to all mandatory fields, `UNIQUE` on `organizers.organizer_email`, `speakers.speaker_name`, and `booking_sessions(booking_id, session_code)`, `DEFAULT 'CONFIRMED'` on `bookings.booking_status`, and `CHECK` constraints (`venue_capacity > 0`, `ticket_price >= 0.00`, `tickets_booked > 0`, and `booking_status IN ('CONFIRMED', 'PENDING', 'CANCELLED')`).

### Code / Query Used
Full DDL script is saved in [`task2_schema_ddl.sql`](task2_schema_ddl.sql):

```sql
CREATE TABLE organizers (
    organizer_id    INT           NOT NULL AUTO_INCREMENT,
    organizer_name  VARCHAR(100)  NOT NULL,
    organizer_email VARCHAR(100)  NOT NULL,
    PRIMARY KEY (organizer_id),
    CONSTRAINT uq_organizers_email UNIQUE (organizer_email)
) ENGINE=InnoDB;

CREATE TABLE venues (
    venue_code     VARCHAR(20)   NOT NULL,
    venue_name     VARCHAR(100)  NOT NULL,
    venue_city     VARCHAR(50)   NOT NULL,
    venue_capacity INT           NOT NULL,
    PRIMARY KEY (venue_code),
    CONSTRAINT chk_venues_capacity CHECK (venue_capacity > 0)
) ENGINE=InnoDB;

CREATE TABLE events (
    event_id     INT           NOT NULL AUTO_INCREMENT,
    event_title  VARCHAR(150)  NOT NULL,
    organizer_id INT           NOT NULL,
    venue_code   VARCHAR(20)   NOT NULL,
    PRIMARY KEY (event_id),
    CONSTRAINT fk_events_organizer FOREIGN KEY (organizer_id) REFERENCES organizers (organizer_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_events_venue FOREIGN KEY (venue_code) REFERENCES venues (venue_code) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE bookings (
    booking_id     INT          NOT NULL,
    event_id       INT          NOT NULL,
    booking_date   DATE         NOT NULL,
    booking_status VARCHAR(20)  NOT NULL DEFAULT 'CONFIRMED',
    PRIMARY KEY (booking_id),
    CONSTRAINT fk_bookings_event FOREIGN KEY (event_id) REFERENCES events (event_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_bookings_status CHECK (booking_status IN ('CONFIRMED', 'PENDING', 'CANCELLED'))
) ENGINE=InnoDB;

CREATE TABLE booking_sessions (
    session_booking_id INT           NOT NULL AUTO_INCREMENT,
    booking_id         INT           NOT NULL,
    session_code       VARCHAR(20)   NOT NULL,
    ticket_category    VARCHAR(50)   NOT NULL,
    ticket_price       DECIMAL(8,2)  NOT NULL,
    tickets_booked     INT           NOT NULL,
    PRIMARY KEY (session_booking_id),
    CONSTRAINT uq_booking_session UNIQUE (booking_id, session_code),
    CONSTRAINT fk_booking_sessions_booking FOREIGN KEY (booking_id) REFERENCES bookings (booking_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_booking_sessions_price CHECK (ticket_price >= 0.00),
    CONSTRAINT chk_booking_sessions_tickets CHECK (tickets_booked > 0)
) ENGINE=InnoDB;

CREATE TABLE speakers (
    speaker_id   INT           NOT NULL AUTO_INCREMENT,
    speaker_name VARCHAR(100)  NOT NULL,
    PRIMARY KEY (speaker_id),
    CONSTRAINT uq_speakers_name UNIQUE (speaker_name)
) ENGINE=InnoDB;

CREATE TABLE session_speakers (
    session_booking_id INT NOT NULL,
    speaker_id         INT NOT NULL,
    PRIMARY KEY (session_booking_id, speaker_id),
    CONSTRAINT fk_session_speakers_session FOREIGN KEY (session_booking_id) REFERENCES booking_sessions (session_booking_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_session_speakers_speaker FOREIGN KEY (speaker_id) REFERENCES speakers (speaker_id) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;
```

### Evidence: Table Verification (SHOW TABLES / DESCRIBE)
Executed `task2_schema_ddl.sql` against MySQL Community Server `26.7.0`:

```text
+----------------------------+
| Tables_in_eventhub_midterm |
+----------------------------+
| booking_sessions           |
| bookings                   |
| event_booking_flat         |
| events                     |
| organizers                 |
| session_speakers           |
| speakers                   |
| venues                     |
+----------------------------+

-- DESCRIBE organizers;
+-----------------+--------------+------+-----+---------+----------------+
| Field           | Type         | Null | Key | Default | Extra          |
+-----------------+--------------+------+-----+---------+----------------+
| organizer_id    | int          | NO   | PRI | NULL    | auto_increment |
| organizer_name  | varchar(100) | NO   |     | NULL    |                |
| organizer_email | varchar(100) | NO   | UNI | NULL    |                |
+-----------------+--------------+------+-----+---------+----------------+

-- DESCRIBE venues;
+----------------+--------------+------+-----+---------+-------+
| Field          | Type         | Null | Key | Default | Extra |
+----------------+--------------+------+-----+---------+-------+
| venue_code     | varchar(20)  | NO   | PRI | NULL    |       |
| venue_name     | varchar(100) | NO   |     | NULL    |       |
| venue_city     | varchar(50)  | NO   |     | NULL    |       |
| venue_capacity | int          | NO   |     | NULL    |       |
+----------------+--------------+------+-----+---------+-------+

-- DESCRIBE events;
+--------------+--------------+------+-----+---------+----------------+
| Field        | Type         | Null | Key | Default | Extra          |
+--------------+--------------+------+-----+---------+----------------+
| event_id     | int          | NO   | PRI | NULL    | auto_increment |
| event_title  | varchar(150) | NO   |     | NULL    |                |
| organizer_id | int          | NO   | MUL | NULL    |                |
| venue_code   | varchar(20)  | NO   | MUL | NULL    |                |
+--------------+--------------+------+-----+---------+----------------+

-- DESCRIBE bookings;
+----------------+-------------+------+-----+-----------+-------+
| Field          | Type        | Null | Key | Default   | Extra |
+----------------+-------------+------+-----+-----------+-------+
| booking_id     | int         | NO   | PRI | NULL      |       |
| event_id       | int         | NO   | MUL | NULL      |       |
| booking_date   | date        | NO   |     | NULL      |       |
| booking_status | varchar(20) | NO   |     | CONFIRMED |       |
+----------------+-------------+------+-----+-----------+-------+

-- DESCRIBE booking_sessions;
+--------------------+--------------+------+-----+---------+----------------+
| Field              | Type         | Null | Key | Default | Extra          |
+--------------------+--------------+------+-----+---------+----------------+
| session_booking_id | int          | NO   | PRI | NULL    | auto_increment |
| booking_id         | int          | NO   | MUL | NULL    |                |
| session_code       | varchar(20)  | NO   |     | NULL    |                |
| ticket_category    | varchar(50)  | NO   |     | NULL    |                |
| ticket_price       | decimal(8,2) | NO   |     | NULL    |                |
| tickets_booked     | int          | NO   |     | NULL    |                |
+--------------------+--------------+------+-----+---------+----------------+

-- DESCRIBE speakers;
+--------------+--------------+------+-----+---------+----------------+
| Field        | Type         | Null | Key | Default | Extra          |
+--------------+--------------+------+-----+---------+----------------+
| speaker_id   | int          | NO   | PRI | NULL    | auto_increment |
| speaker_name | varchar(100) | NO   | UNI | NULL    |                |
+--------------+--------------+------+-----+---------+----------------+

-- DESCRIBE session_speakers;
+--------------------+------+------+-----+---------+-------+
| Field              | Type | Null | Key | Default | Extra |
+--------------------+------+------+-----+---------+-------+
| session_booking_id | int  | NO   | PRI | NULL    |       |
| speaker_id         | int  | NO   | PRI | NULL    |       |
+--------------------+------+------+-----+---------+-------+
```

### Reflection
Which table in your schema needed a composite primary key, and why?
`session_speakers` needed a composite primary key `(session_booking_id, speaker_id)` because it is the junction table resolving the many-to-many relationship between `booking_sessions` and `speakers`. Neither `session_booking_id` alone (a session can host multiple speakers) nor `speaker_id` alone (a speaker can present in multiple sessions) uniquely identifies a row, whereas their combined pair guarantees uniqueness and prevents assigning the same speaker twice to the same session booking.



---

## Task 3: Data Migration & Safe DML Operations

### Approach
To migrate data from `event_booking_flat` into the 7 normalized 3NF tables without data loss ([task3_dml_operations.sql](task3_dml_operations.sql)), I inserted distinct parent entities first (`organizers`, `venues`), followed by `events`, `bookings`, and `booking_sessions`. To split the comma-separated `speaker_list` into atomic rows without hardcoding, I used `JSON_TABLE` with `TRIM()` to extract all 7 distinct speakers into `speakers` and then joined back to `booking_sessions` and `speakers` to populate all 11 links in `session_speakers`. Afterward, I added `'V-CAMPUS'` and followed the 4-step Safe Change Loop (preview rows -> confirm target count -> execute targeted DML -> verify results) for both the 10% price increase and the removal of `'V-TEMP'`.

### Code / Query Used
Full migration and DML script is saved in [`task3_dml_operations.sql`](task3_dml_operations.sql):

```sql
INSERT INTO organizers (organizer_id, organizer_name, organizer_email)
SELECT DISTINCT organizer_id, organizer_name, organizer_email
FROM event_booking_flat ORDER BY organizer_id;

INSERT INTO venues (venue_code, venue_name, venue_city, venue_capacity)
SELECT DISTINCT venue_code, venue_name, venue_city, venue_capacity
FROM event_booking_flat ORDER BY venue_code;

INSERT INTO events (event_title, organizer_id, venue_code)
SELECT event_title, organizer_id, venue_code
FROM event_booking_flat
GROUP BY event_title, organizer_id, venue_code
ORDER BY MIN(booking_id);

INSERT INTO bookings (booking_id, event_id, booking_date)
SELECT DISTINCT f.booking_id, e.event_id, f.booking_date
FROM event_booking_flat f
INNER JOIN events e
    ON f.event_title = e.event_title AND f.organizer_id = e.organizer_id AND f.venue_code = e.venue_code
ORDER BY f.booking_id;

INSERT INTO booking_sessions (booking_id, session_code, ticket_category, ticket_price, tickets_booked)
SELECT booking_id, session_code, ticket_category, ticket_price, tickets_booked
FROM event_booking_flat ORDER BY booking_id, session_code;

INSERT INTO speakers (speaker_name)
SELECT DISTINCT TRIM(jt.raw_speaker) AS speaker_name
FROM event_booking_flat f
CROSS JOIN JSON_TABLE(CONCAT('["', REPLACE(f.speaker_list, ',', '","'), '"]'), '$[*]' COLUMNS (raw_speaker VARCHAR(100) PATH '$')) jt
WHERE f.speaker_list IS NOT NULL AND TRIM(jt.raw_speaker) <> ''
ORDER BY speaker_name;

INSERT INTO session_speakers (session_booking_id, speaker_id)
SELECT DISTINCT bs.session_booking_id, s.speaker_id
FROM event_booking_flat f
INNER JOIN booking_sessions bs ON f.booking_id = bs.booking_id AND f.session_code = bs.session_code
CROSS JOIN JSON_TABLE(CONCAT('["', REPLACE(f.speaker_list, ',', '","'), '"]'), '$[*]' COLUMNS (raw_speaker VARCHAR(100) PATH '$')) jt
INNER JOIN speakers s ON TRIM(jt.raw_speaker) = s.speaker_name
ORDER BY bs.session_booking_id, s.speaker_id;

-- Add new venue V-CAMPUS
INSERT INTO venues (venue_code, venue_name, venue_city, venue_capacity)
VALUES ('V-CAMPUS', 'University Amphitheater', 'Quezon City', 500);
```

Migrated row counts verified: `organizers=4`, `venues=3` (then `4` with `V-CAMPUS`), `events=6`, `bookings=6`, `booking_sessions=7`, `speakers=7`, `session_speakers=11`.

### Safe Change Loop: 10% Ticket Price Increase

- **Step 1 (Preview Rows):**
  ```sql
  SELECT session_booking_id, booking_id, session_code, ticket_category,
         ticket_price AS current_price, ROUND(ticket_price * 1.10, 2) AS projected_price
  FROM booking_sessions
  WHERE ticket_price > 400.00
  ORDER BY session_booking_id;
  ```
  Previewed 4 rows: `(101, SESS-A1, Standard, 500.00 -> 550.00)`, `(101, SESS-A2, VIP, 1200.00 -> 1320.00)`, `(105, SESS-D1, VIP, 1500.00 -> 1650.00)`, `(106, SESS-D2, Standard, 600.00 -> 660.00)`.
- **Step 2 (Confirm Target Count):**
  ```sql
  SELECT COUNT(*) AS target_row_count FROM booking_sessions WHERE ticket_price > 400.00;
  -- Output: target_row_count = 4
  ```
- **Step 3 (Execute UPDATE):**
  ```sql
  UPDATE booking_sessions
  SET ticket_price = ROUND(ticket_price * 1.10, 2)
  WHERE ticket_price > 400.00;
  ```
- **Step 4 (Verify Changes):**
  ```sql
  SELECT session_booking_id, booking_id, session_code, ticket_category, ticket_price AS updated_price
  FROM booking_sessions
  ORDER BY session_booking_id;
  ```
  Verified updated prices: `550.00`, `1320.00`, `350.00`, `250.00`, `350.00`, `1650.00`, `660.00`.

### Safe Change Loop: DELETE of `V-TEMP`
- **Step 1 (Preview Rows):**
  ```sql
  INSERT INTO venues (venue_code, venue_name, venue_city, venue_capacity)
  VALUES ('V-TEMP', 'Temporary Pop-up Pavilion', 'Makati', 60);

  SELECT venue_code, venue_name, venue_city, venue_capacity
  FROM venues WHERE venue_code = 'V-TEMP';
  -- Output: V-TEMP | Temporary Pop-up Pavilion | Makati | 60
  ```
- **Step 2 (Confirm Target Count):**
  ```sql
  SELECT COUNT(*) AS target_row_count FROM venues WHERE venue_code = 'V-TEMP';
  -- Output: target_row_count = 1
  ```
- **Step 3 (Execute DELETE):**
  ```sql
  DELETE FROM venues WHERE venue_code = 'V-TEMP';
  ```
- **Step 4 (Verify Changes):**
  ```sql
  SELECT venue_code, venue_name, venue_city, venue_capacity
  FROM venues WHERE venue_code = 'V-TEMP';
  -- Output: Empty set (0 rows)

  SELECT venue_code, venue_name, venue_city, venue_capacity FROM venues ORDER BY venue_code;
  -- Remaining 4 venues: V-BAY, V-CAMPUS, V-METRO, V-PARK
  ```

### Evidence: Constraint Protection Verification

- **Invalid SQL Statement:**
  ```sql
  INSERT INTO booking_sessions (booking_id, session_code, ticket_category, ticket_price, tickets_booked)
  VALUES (101, 'SESS-ERR', 'Promo', -100.00, 1);
  ```
- **MySQL Error Message Received:**
  ```text
  ERROR 3819 (HY000) at line 1: Check constraint 'chk_booking_sessions_price' is violated.
  ```

### Reflection
Why is the `DELETE` targeted by primary key rather than by venue name?
`venue_name` is a non-unique descriptive attribute, so targeting a `DELETE` by `venue_name` risks deleting multiple venues that happen to share a name or failing silently on subtle casing/spacing differences. Targeting by the primary key (`venue_code = 'V-TEMP'`) guarantees exact single-row precision (`target_row_count = 1`) and prevents collateral data loss.



---

## Task 4: Filtering, Functions & Aggregate Analytics

### Approach
To build the Week 7–8 analytical queries ([task4_analytics.sql](task4_analytics.sql)), I used explicit parentheses around the `OR` condition in Query 1 so `AND` binds the date window strictly to both alternative ticket criteria. In Query 2, I formatted organizer cards with `CONCAT()` and calculated elapsed days to `'2025-05-01'` with `DATEDIFF()`. In Query 3, I applied `LIKE '%City'` and `LIKE 'M%'` against `venues.venue_city`. Finally, in Query 4, I grouped `booking_sessions` by `ticket_category` and used `HAVING SUM(tickets_booked) >= 5` to filter post-aggregation totals.

### Query 1: Compound Logical Filtering with Precedence
**SQL Query:**
```sql
SELECT
    b.booking_id,
    bs.session_code,
    b.booking_date,
    bs.ticket_category,
    bs.ticket_price,
    bs.tickets_booked
FROM bookings b
INNER JOIN booking_sessions bs
    ON b.booking_id = bs.booking_id
WHERE b.booking_date BETWEEN '2025-04-10' AND '2025-04-20'
  AND (bs.ticket_category = 'VIP' OR bs.ticket_price > 500.00)
ORDER BY b.booking_date, b.booking_id, bs.session_code;
```
**Output:**
```text
+------------+--------------+--------------+-----------------+--------------+----------------+
| booking_id | session_code | booking_date | ticket_category | ticket_price | tickets_booked |
+------------+--------------+--------------+-----------------+--------------+----------------+
|        101 | SESS-A1      | 2025-04-10   | Standard        |       550.00 |              4 |
|        101 | SESS-A2      | 2025-04-10   | VIP             |      1320.00 |              2 |
|        105 | SESS-D1      | 2025-04-20   | VIP             |      1650.00 |              1 |
+------------+--------------+--------------+-----------------+--------------+----------------+
```

### Query 2: Scalar String & Date Functions
**SQL Query:**
```sql
SELECT
    b.booking_id,
    e.event_title,
    CONCAT(o.organizer_name, ' <', o.organizer_email, '>') AS contact_card,
    b.booking_date,
    DATEDIFF('2025-05-01', b.booking_date) AS days_elapsed_to_may_01
FROM bookings b
INNER JOIN events e
    ON b.event_id = e.event_id
INNER JOIN organizers o
    ON e.organizer_id = o.organizer_id
ORDER BY b.booking_id;
```
**Output:**
```text
+------------+-----------------------------+-------------------------------------------------+--------------+------------------------+
| booking_id | event_title                 | contact_card                                    | booking_date | days_elapsed_to_may_01 |
+------------+-----------------------------+-------------------------------------------------+--------------+------------------------+
|        101 | Modern Web & DB Summit      | Tech Forward PH <info@techforward.ph>           | 2025-04-10   |                     21 |
|        102 | Urban Ecology Seminar       | Green Earth Initiative <contact@greenearth.org> | 2025-04-12   |                     19 |
|        103 | AI & Cloud Infrastructure   | Innovate Campus Lab <lead@innovatecampus.edu>   | 2025-04-15   |                     16 |
|        104 | Community Climate Action    | Green Earth Initiative <contact@greenearth.org> | 2025-04-18   |                     13 |
|        105 | Health Informatics 2025     | Digital Health Alliance <care@digitalhealth.ph> | 2025-04-20   |                     11 |
|        106 | Telemedicine Implementation | Digital Health Alliance <care@digitalhealth.ph> | 2025-04-22   |                      9 |
+------------+-----------------------------+-------------------------------------------------+--------------+------------------------+
```

### Query 3: Pattern Matching with LIKE Wildcards
**SQL Query:**
```sql
SELECT
    venue_code,
    venue_name,
    venue_city,
    venue_capacity
FROM venues
WHERE venue_city LIKE '%City'
   OR venue_city LIKE 'M%'
ORDER BY venue_city, venue_code;
```
**Output:**
```text
+------------+-------------------------+-------------+----------------+
| venue_code | venue_name              | venue_city  | venue_capacity |
+------------+-------------------------+-------------+----------------+
| V-BAY      | Bayview Convention Hall | Manila      |            150 |
| V-CAMPUS   | University Amphitheater | Quezon City |            500 |
| V-METRO    | Metro Tech Auditorium   | Quezon City |            300 |
+------------+-------------------------+-------------+----------------+
```

### Query 4: GROUP BY and HAVING Summary
**SQL Query:**
```sql
SELECT
    ticket_category,
    SUM(tickets_booked) AS total_tickets_booked,
    SUM(tickets_booked * ticket_price) AS gross_revenue
FROM booking_sessions
GROUP BY ticket_category
HAVING SUM(tickets_booked) >= 5
ORDER BY gross_revenue DESC;
```
**Output:**
```text
+-----------------+----------------------+---------------+
| ticket_category | total_tickets_booked | gross_revenue |
+-----------------+----------------------+---------------+
| Standard        |                   18 |       8960.00 |
| Student         |                   10 |       2500.00 |
+-----------------+----------------------+---------------+
```

### Reflection
Why does Query 4 filter with `HAVING` instead of `WHERE`?
In SQL execution order, `WHERE` filters individual rows *before* `GROUP BY` forms groups and before aggregate functions (`SUM()`, `COUNT()`, `AVG()`) are computed, so `WHERE SUM(tickets_booked) >= 5` causes a syntax/semantic error. `HAVING` evaluates *after* `GROUP BY`, allowing us to filter aggregated category groups (`Standard` = 18 tickets, `Student` = 10 tickets, excluding `VIP` = 3 tickets).



---

## Task 5: Multi-Table Joins & Outer Join Diagnostics

### Approach
To rebuild unified reports and diagnose unlinked venues ([task5_joins.sql](task5_joins.sql)), I joined `booking_sessions -> bookings -> events -> venues -> organizers` strictly via their primary/foreign key pairs (`booking_id`, `event_id`, `venue_code`, `organizer_id`) so no Cartesian fan-out occurs. For the unbooked-venue diagnostic, I started from `venues` as the preserved left table and used `LEFT JOIN` through `events` and `bookings` with `WHERE b.booking_id IS NULL`. Finally, I compared placing `bs.ticket_category = 'VIP'` in `WHERE` versus in the `LEFT JOIN ... ON` predicate.

### 1. Multi-Table INNER JOIN
**SQL Query:**
```sql
SELECT
    b.booking_id,
    bs.session_code,
    e.event_title,
    o.organizer_name,
    v.venue_name,
    bs.ticket_category,
    bs.tickets_booked,
    (bs.tickets_booked * bs.ticket_price) AS total_price
FROM booking_sessions bs
INNER JOIN bookings b
    ON bs.booking_id = b.booking_id
INNER JOIN events e
    ON b.event_id = e.event_id
INNER JOIN venues v
    ON e.venue_code = v.venue_code
INNER JOIN organizers o
    ON e.organizer_id = o.organizer_id
ORDER BY b.booking_id, bs.session_code;
```
**Output:**
```text
+------------+--------------+-----------------------------+-------------------------+------------------------------+-----------------+----------------+-------------+
| booking_id | session_code | event_title                 | organizer_name          | venue_name                   | ticket_category | tickets_booked | total_price |
+------------+--------------+-----------------------------+-------------------------+------------------------------+-----------------+----------------+-------------+
|        101 | SESS-A1      | Modern Web & DB Summit      | Tech Forward PH         | Metro Tech Auditorium        | Standard        |              4 |     2200.00 |
|        101 | SESS-A2      | Modern Web & DB Summit      | Tech Forward PH         | Metro Tech Auditorium        | VIP             |              2 |     2640.00 |
|        102 | SESS-B1      | Urban Ecology Seminar       | Green Earth Initiative  | Bayview Convention Hall      | Standard        |              5 |     1750.00 |
|        103 | SESS-A1      | AI & Cloud Infrastructure   | Innovate Campus Lab     | Metro Tech Auditorium        | Student         |             10 |     2500.00 |
|        104 | SESS-C1      | Community Climate Action    | Green Earth Initiative  | Bayview Convention Hall      | Standard        |              3 |     1050.00 |
|        105 | SESS-D1      | Health Informatics 2025     | Digital Health Alliance | Greenfield Innovation Center | VIP             |              1 |     1650.00 |
|        106 | SESS-D2      | Telemedicine Implementation | Digital Health Alliance | Greenfield Innovation Center | Standard        |              6 |     3960.00 |
+------------+--------------+-----------------------------+-------------------------+------------------------------+-----------------+----------------+-------------+
```

### 2. Finding Unbooked Venues (LEFT JOIN ... IS NULL)
**SQL Query:**
```sql
SELECT
    v.venue_code,
    v.venue_name,
    v.venue_city,
    v.venue_capacity
FROM venues v
LEFT JOIN events e
    ON v.venue_code = e.venue_code
LEFT JOIN bookings b
    ON e.event_id = b.event_id
WHERE b.booking_id IS NULL
ORDER BY v.venue_code;
```
**Output:**
```text
+------------+-------------------------+-------------+----------------+
| venue_code | venue_name              | venue_city  | venue_capacity |
+------------+-------------------------+-------------+----------------+
| V-CAMPUS   | University Amphitheater | Quezon City |            500 |
+------------+-------------------------+-------------+----------------+
```

### 3. The "Silent Inner Join" Trap Comparison
- **Version A (Flawed WHERE filter):**
  ```sql
  SELECT
      v.venue_code,
      v.venue_name,
      e.event_title,
      b.booking_id,
      bs.session_code,
      bs.ticket_category,
      bs.ticket_price
  FROM venues v
  LEFT JOIN events e ON v.venue_code = e.venue_code
  LEFT JOIN bookings b ON e.event_id = b.event_id
  LEFT JOIN booking_sessions bs ON b.booking_id = bs.booking_id
  WHERE bs.ticket_category = 'VIP'
  ORDER BY v.venue_code, b.booking_id, bs.session_code;
  ```
  *Result / Behavior:* Returns only **2 rows** (`V-METRO` booking `101/SESS-A2` and `V-PARK` booking `105/SESS-D1`). Unbooked venue `V-CAMPUS` and non-VIP venue `V-BAY` are silently eliminated.
  ```text
  +------------+------------------------------+-------------------------+------------+--------------+-----------------+--------------+
  | venue_code | venue_name                   | event_title             | booking_id | session_code | ticket_category | ticket_price |
  +------------+------------------------------+-------------------------+------------+--------------+-----------------+--------------+
  | V-METRO    | Metro Tech Auditorium        | Modern Web & DB Summit  |        101 | SESS-A2      | VIP             |      1320.00 |
  | V-PARK     | Greenfield Innovation Center | Health Informatics 2025 |        105 | SESS-D1      | VIP             |      1650.00 |
  +------------+------------------------------+-------------------------+------------+--------------+-----------------+--------------+
  ```
  
- **Version B (Correct ON condition):**
  ```sql
  SELECT
      v.venue_code,
      v.venue_name,
      e.event_title,
      b.booking_id,
      bs.session_code,
      bs.ticket_category,
      bs.ticket_price
  FROM venues v
  LEFT JOIN events e ON v.venue_code = e.venue_code
  LEFT JOIN bookings b ON e.event_id = b.event_id
  LEFT JOIN booking_sessions bs
      ON b.booking_id = bs.booking_id
     AND bs.ticket_category = 'VIP'
  ORDER BY v.venue_code, b.booking_id, bs.session_code;
  ```
  *Result / Behavior:* Returns **7 rows** covering all **4 venues** (`V-BAY`, `V-CAMPUS`, `V-METRO`, `V-PARK`), preserving `V-CAMPUS` and non-VIP bookings with `NULL` values in the VIP session columns.
  ```text
  +------------+------------------------------+-----------------------------+------------+--------------+-----------------+--------------+
  | venue_code | venue_name                   | event_title                 | booking_id | session_code | ticket_category | ticket_price |
  +------------+------------------------------+-----------------------------+------------+--------------+-----------------+--------------+
  | V-BAY      | Bayview Convention Hall      | Urban Ecology Seminar       |        102 | NULL         | NULL            |         NULL |
  | V-BAY      | Bayview Convention Hall      | Community Climate Action    |        104 | NULL         | NULL            |         NULL |
  | V-CAMPUS   | University Amphitheater      | NULL                        |       NULL | NULL         | NULL            |         NULL |
  | V-METRO    | Metro Tech Auditorium        | Modern Web & DB Summit      |        101 | SESS-A2      | VIP             |      1320.00 |
  | V-METRO    | Metro Tech Auditorium        | AI & Cloud Infrastructure   |        103 | NULL         | NULL            |         NULL |
  | V-PARK     | Greenfield Innovation Center | Health Informatics 2025     |        105 | SESS-D1      | VIP             |      1650.00 |
  | V-PARK     | Greenfield Innovation Center | Telemedicine Implementation |        106 | NULL         | NULL            |         NULL |
  +------------+------------------------------+-----------------------------+------------+--------------+-----------------+--------------+
  ```
  
- **Technical Explanation:**
  In SQL evaluation order, `LEFT JOIN ... ON` runs first and preserves unmatched left-side rows by padding right-side columns (`bs.*`) with `NULL`. The `WHERE` clause executes *after* the join is materialized. In Version A, `WHERE bs.ticket_category = 'VIP'` evaluates `NULL = 'VIP'` for unbooked venues (`V-CAMPUS`) and non-VIP bookings (`V-BAY`), which yields SQL `UNKNOWN` (treated as false by `WHERE`), discarding those preserved rows and silently collapsing the outer join into an `INNER JOIN`. Placing `AND bs.ticket_category = 'VIP'` inside the `ON` clause filters *which right-table rows may match* during the join itself while still preserving every left-side venue row.

### Reflection
Why is `= NULL` the wrong way to find unbooked venues, and what is the correct test?
In SQL three-valued logic, `NULL` represents an unknown/missing value rather than a literal value, so any equality comparison `b.booking_id = NULL` evaluates to `UNKNOWN` (never `TRUE`), returning zero rows. The correct test is the `IS NULL` predicate (`WHERE b.booking_id IS NULL`), which specifically checks for the absence of a value.



---

## Task 6: Schema Evolution & Cross-Week Synthesis

### Approach
To evolve the `venues` table without invalidating existing rows ([task6_synthesis.sql](task6_synthesis.sql)), I added `venue_status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE'` via `ALTER TABLE` along with the named `CHECK` constraint `chk_venues_status` restricting values to `'ACTIVE'`, `'RENOVATION'`, or `'INACTIVE'`. I chose `'ACTIVE'` as the default because all existing operational venues (`V-BAY`, `V-CAMPUS`, `V-METRO`, `V-PARK`) were actively hosting or available for events prior to marking `'V-PARK'` under renovation. After verifying that `'CLOSED'` is rejected with `ERROR 3819`, I combined Weeks 7–9 skills into the final synthesis query joining `venues -> events -> bookings -> booking_sessions`.

### 1. ALTER TABLE Statement & Status Constraint
```sql
ALTER TABLE venues
    ADD COLUMN venue_status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',
    ADD CONSTRAINT chk_venues_status
        CHECK (venue_status IN ('ACTIVE', 'RENOVATION', 'INACTIVE'));

DESCRIBE venues;
```
Verification output:
```text
+----------------+--------------+------+-----+---------+-------+
| Field          | Type         | Null | Key | Default | Extra |
+----------------+--------------+------+-----+---------+-------+
| venue_code     | varchar(20)  | NO   | PRI | NULL    |       |
| venue_name     | varchar(100) | NO   |     | NULL    |       |
| venue_city     | varchar(50)  | NO   |     | NULL    |       |
| venue_capacity | int          | NO   |     | NULL    |       |
| venue_status   | varchar(20)  | NO   |     | ACTIVE  |       |
+----------------+--------------+------+-----+---------+-------+
```

### 2. Targeted Primary-Key UPDATE
```sql
SELECT venue_code, venue_name, venue_status
FROM venues
WHERE venue_code = 'V-PARK';

UPDATE venues
SET venue_status = 'RENOVATION'
WHERE venue_code = 'V-PARK';

SELECT venue_code, venue_name, venue_city, venue_capacity, venue_status
FROM venues
ORDER BY venue_code;
```
Verification output:
```text
+------------+------------------------------+-------------+----------------+--------------+
| venue_code | venue_name                   | venue_city  | venue_capacity | venue_status |
+------------+------------------------------+-------------+----------------+--------------+
| V-BAY      | Bayview Convention Hall      | Manila      |            150 | ACTIVE       |
| V-CAMPUS   | University Amphitheater      | Quezon City |            500 | ACTIVE       |
| V-METRO    | Metro Tech Auditorium        | Quezon City |            300 | ACTIVE       |
| V-PARK     | Greenfield Innovation Center | Pasig       |             80 | RENOVATION   |
+------------+------------------------------+-------------+----------------+--------------+
```

### 3. Constraint Test (invalid status)
- **Invalid SQL Statement:**
  ```sql
  UPDATE venues
  SET venue_status = 'CLOSED'
  WHERE venue_code = 'V-METRO';
  ```
- **MySQL Error Message Received:**
  ```text
  ERROR 3819 (HY000) at line 1: Check constraint 'chk_venues_status' is violated.
  ```

### 4. Integrated Synthesis Report Query
**SQL Query:**
```sql
SELECT
    v.venue_name,
    v.venue_city,
    COUNT(bs.session_booking_id) AS total_bookings,
    SUM(bs.tickets_booked) AS total_attendees,
    ROUND(AVG(bs.ticket_price), 2) AS avg_ticket_price,
    SUM(bs.tickets_booked * bs.ticket_price) AS total_revenue
FROM venues v
INNER JOIN events e
    ON v.venue_code = e.venue_code
INNER JOIN bookings b
    ON e.event_id = b.event_id
INNER JOIN booking_sessions bs
    ON b.booking_id = bs.booking_id
WHERE v.venue_status = 'ACTIVE'
GROUP BY v.venue_name, v.venue_city
HAVING AVG(bs.ticket_price) > 300.00
ORDER BY total_revenue DESC;
```
**Output:**
```text
+-------------------------+-------------+----------------+-----------------+------------------+---------------+
| venue_name              | venue_city  | total_bookings | total_attendees | avg_ticket_price | total_revenue |
+-------------------------+-------------+----------------+-----------------+------------------+---------------+
| Metro Tech Auditorium   | Quezon City |              3 |              16 |           706.67 |       7340.00 |
| Bayview Convention Hall | Manila      |              2 |               8 |           350.00 |       2800.00 |
+-------------------------+-------------+----------------+-----------------+------------------+---------------+
```

### Reflection
Why does adding `NOT NULL DEFAULT 'ACTIVE'` succeed on a table that already holds rows?
When adding a `NOT NULL` column to a populated table, MySQL must supply a non-null value for every pre-existing row. Because `DEFAULT 'ACTIVE'` is specified, MySQL automatically backfills `'ACTIVE'` into `venue_status` for all 4 existing rows (`V-BAY`, `V-CAMPUS`, `V-METRO`, `V-PARK`), satisfying both `NOT NULL` and `chk_venues_status` without failing on missing values.



---

## Task 7: Self-Review & Reflection

### Self-Audit Checklist
- [x] All three anomalies (update, insert, delete) clearly explained with examples
- [x] Schema systematically normalized from flat table $\rightarrow$ 1NF $\rightarrow$ 2NF $\rightarrow$ 3NF
- [x] Speakers modeled with a junction table
- [x] All primary keys underlined and foreign keys marked in schema notation
- [x] DDL created with `NOT NULL`, `UNIQUE`, `DEFAULT`, and `CHECK` constraints
- [x] 4-step Safe Change Loop followed for the `UPDATE` and the `DELETE`
- [x] Invalid insert correctly triggered and documented MySQL constraint error
- [x] Query 1 properly uses parentheses for `AND` / `OR` operator precedence
- [x] Query 4 properly uses `HAVING` instead of `WHERE` for aggregate filter
- [x] Outer join missing-record query uses `IS NULL` check
- [x] Silent inner join trap clearly explained with both query variations
- [x] `ALTER TABLE` successfully executed and invalid status rejected
- [x] Integrated synthesis report combines joins, aggregation, grouping, and ordering

### Concluding Reflection
1. What was the most significant challenge when decomposing the unnormalized flat table into 3NF, and how did separating entities improve data integrity?  
   The most significant challenge in Task 1 was recognizing that `session_code` alone does not uniquely identify a session across events: in `eventhub_seed.sql`, `'SESS-A1'` appears under both `booking_id = 101` (`Standard`, `500.00`, speakers `Dr. Perez, Engr. Cruz`) and `booking_id = 103` (`Student`, `250.00`, speakers `Dr. Perez, Ms. Lim`). Modeling `booking_sessions` with `session_booking_id` plus `UNIQUE (booking_id, session_code)` and linking `session_speakers` via `(session_booking_id, speaker_id)` prevented cross-booking speaker or price collisions. Separating `organizers`, `venues`, `events`, `bookings`, `booking_sessions`, and `speakers` eliminated all three anomalies from `event_booking_flat`: in Task 3 we inserted `'V-CAMPUS'` independently without dummy bookings, in Task 6 we updated `'V-PARK'`'s `venue_status` in a single primary-key row instead of patching multiple duplicated rows, and MySQL `FOREIGN KEY`, `UNIQUE`, and `CHECK` guardrails (`chk_booking_sessions_price`, `chk_venues_status`) now block invalid data at the storage layer.

2. What are the practical performance tradeoffs between keeping a single flat table versus querying multiple normalized tables using `JOIN`s in a high-traffic production environment?  
   A single flat table avoids runtime `JOIN` overhead on read-heavy queries, whereas our 3NF schema required joining 5 tables in Task 5 (`booking_sessions -> bookings -> events -> venues -> organizers`) and 4 tables in Task 6's synthesis report, increasing CPU/memory work for the optimizer as row volumes grow. However, in a high-traffic OLTP system, keeping a flat table incurs heavy write amplification, lock contention across duplicated rows during updates (such as changing `'V-METRO'` capacity or `'V-PARK'` status), bloated row width from repeated `VARCHAR` strings, and severe inconsistency risks. Normalizing to 3NF makes writes (`INSERT`, `UPDATE`, `DELETE`) fast, compact, and anomaly-free on single primary-key rows, while read performance on multi-table reports can be tuned cleanly with foreign-key indexes, summary views, or targeted caching/materialized reporting tables without sacrificing source-of-truth integrity.
