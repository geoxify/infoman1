-- =============================================================================
-- INFOMAN1 — Midterm Practical Assessment
-- Task 3: Data Migration & Safe DML Operations
-- Database: eventhub_midterm
-- Student: Geoff Benedict P. Cariño (2511028)
-- =============================================================================

USE eventhub_midterm;

-- -----------------------------------------------------------------------------
-- 1. Data Migration from Unnormalized event_booking_flat -> 3NF Tables
-- -----------------------------------------------------------------------------

-- 1a. Populate organizers (distinct organizer entities)
INSERT INTO organizers (organizer_id, organizer_name, organizer_email)
SELECT DISTINCT organizer_id, organizer_name, organizer_email
FROM event_booking_flat
ORDER BY organizer_id;

-- 1b. Populate venues (distinct venue entities)
INSERT INTO venues (venue_code, venue_name, venue_city, venue_capacity)
SELECT DISTINCT venue_code, venue_name, venue_city, venue_capacity
FROM event_booking_flat
ORDER BY venue_code;

-- 1c. Populate events (distinct event definitions linked to organizer and venue)
INSERT INTO events (event_title, organizer_id, venue_code)
SELECT event_title, organizer_id, venue_code
FROM event_booking_flat
GROUP BY event_title, organizer_id, venue_code
ORDER BY MIN(booking_id);

-- 1d. Populate bookings (booking headers using DEFAULT booking_status = 'CONFIRMED')
INSERT INTO bookings (booking_id, event_id, booking_date)
SELECT DISTINCT f.booking_id, e.event_id, f.booking_date
FROM event_booking_flat f
INNER JOIN events e
    ON f.event_title = e.event_title
   AND f.organizer_id = e.organizer_id
   AND f.venue_code = e.venue_code
ORDER BY f.booking_id;

-- 1e. Populate booking_sessions (atomic session ticket bookings)
INSERT INTO booking_sessions (booking_id, session_code, ticket_category, ticket_price, tickets_booked)
SELECT booking_id, session_code, ticket_category, ticket_price, tickets_booked
FROM event_booking_flat
ORDER BY booking_id, session_code;

-- 1f. Populate speakers (split comma-separated speaker_list into atomic rows)
INSERT INTO speakers (speaker_name)
SELECT DISTINCT TRIM(jt.raw_speaker) AS speaker_name
FROM event_booking_flat f
CROSS JOIN JSON_TABLE(
    CONCAT('["', REPLACE(f.speaker_list, ',', '","'), '"]'),
    '$[*]' COLUMNS (raw_speaker VARCHAR(100) PATH '$')
) jt
WHERE f.speaker_list IS NOT NULL
  AND TRIM(jt.raw_speaker) <> ''
ORDER BY speaker_name;

-- 1g. Populate session_speakers (junction table mapping sessions to speakers)
INSERT INTO session_speakers (session_booking_id, speaker_id)
SELECT DISTINCT bs.session_booking_id, s.speaker_id
FROM event_booking_flat f
INNER JOIN booking_sessions bs
    ON f.booking_id = bs.booking_id
   AND f.session_code = bs.session_code
CROSS JOIN JSON_TABLE(
    CONCAT('["', REPLACE(f.speaker_list, ',', '","'), '"]'),
    '$[*]' COLUMNS (raw_speaker VARCHAR(100) PATH '$')
) jt
INNER JOIN speakers s
    ON TRIM(jt.raw_speaker) = s.speaker_name
ORDER BY bs.session_booking_id, s.speaker_id;

-- Verify migrated row counts
SELECT
    (SELECT COUNT(*) FROM organizers)       AS organizers_count,
    (SELECT COUNT(*) FROM venues)           AS venues_count,
    (SELECT COUNT(*) FROM events)           AS events_count,
    (SELECT COUNT(*) FROM bookings)         AS bookings_count,
    (SELECT COUNT(*) FROM booking_sessions) AS booking_sessions_count,
    (SELECT COUNT(*) FROM speakers)         AS speakers_count,
    (SELECT COUNT(*) FROM session_speakers) AS session_speakers_count;

-- -----------------------------------------------------------------------------
-- 2. Add New Venue: V-CAMPUS
-- -----------------------------------------------------------------------------
INSERT INTO venues (venue_code, venue_name, venue_city, venue_capacity)
VALUES ('V-CAMPUS', 'University Amphitheater', 'Quezon City', 500);

SELECT venue_code, venue_name, venue_city, venue_capacity
FROM venues
WHERE venue_code = 'V-CAMPUS';

-- -----------------------------------------------------------------------------
-- 3. Safe Change Loop: 10% Price Increase on Tickets Priced Above 400.00
-- -----------------------------------------------------------------------------

-- Step 1: Preview target ticket categories and prices
SELECT
    session_booking_id,
    booking_id,
    session_code,
    ticket_category,
    ticket_price AS current_price,
    ROUND(ticket_price * 1.10, 2) AS projected_price
FROM booking_sessions
WHERE ticket_price > 400.00
ORDER BY session_booking_id;

-- Step 2: Confirm target row count
SELECT COUNT(*) AS target_row_count
FROM booking_sessions
WHERE ticket_price > 400.00;

-- Step 3: Execute targeted UPDATE
UPDATE booking_sessions
SET ticket_price = ROUND(ticket_price * 1.10, 2)
WHERE ticket_price > 400.00;

-- Step 4: Verify modification with follow-up SELECT
SELECT
    session_booking_id,
    booking_id,
    session_code,
    ticket_category,
    ticket_price AS updated_price
FROM booking_sessions
ORDER BY session_booking_id;

-- -----------------------------------------------------------------------------
-- 4. Safe Change Loop: Insert and DELETE Temporary Venue V-TEMP by Primary Key
-- -----------------------------------------------------------------------------

-- Insert temporary venue V-TEMP
INSERT INTO venues (venue_code, venue_name, venue_city, venue_capacity)
VALUES ('V-TEMP', 'Temporary Pop-up Pavilion', 'Makati', 60);

-- Step 1: Preview target row using primary key
SELECT venue_code, venue_name, venue_city, venue_capacity
FROM venues
WHERE venue_code = 'V-TEMP';

-- Step 2: Confirm target row count
SELECT COUNT(*) AS target_row_count
FROM venues
WHERE venue_code = 'V-TEMP';

-- Step 3: Execute targeted DELETE using primary key
DELETE FROM venues
WHERE venue_code = 'V-TEMP';

-- Step 4: Verify deletion (empty set) and confirm remaining venues
SELECT venue_code, venue_name, venue_city, venue_capacity
FROM venues
WHERE venue_code = 'V-TEMP';

SELECT venue_code, venue_name, venue_city, venue_capacity
FROM venues
ORDER BY venue_code;

-- -----------------------------------------------------------------------------
-- 5. Constraint Protection Test: Negative Ticket Price (-100.00)
-- -----------------------------------------------------------------------------
-- Executed separately to verify CHECK constraint (chk_booking_sessions_price);
-- kept commented below so this script completes cleanly without aborting.
--
-- INSERT INTO booking_sessions (booking_id, session_code, ticket_category, ticket_price, tickets_booked)
-- VALUES (101, 'SESS-ERR', 'Promo', -100.00, 1);
--
-- MySQL Error Message Received:
-- ERROR 3819 (HY000): Check constraint 'chk_booking_sessions_price' is violated.
