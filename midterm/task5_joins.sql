-- =============================================================================
-- INFOMAN1 — Midterm Practical Assessment
-- Task 5: Multi-Table Joins & Outer Join Diagnostics (Week 9)
-- Database: eventhub_midterm
-- Student: Geoff Benedict P. Cariño (2511028)
-- =============================================================================

USE eventhub_midterm;

-- -----------------------------------------------------------------------------
-- 1. Lossless Multi-Table INNER JOIN (booking_sessions -> bookings -> events -> venues -> organizers)
-- Reconstructs the full booking view using explicit ON key predicates.
-- -----------------------------------------------------------------------------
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

-- -----------------------------------------------------------------------------
-- 2. Outer Join Missing-Record Diagnostic (Preserve-Then-Filter Pattern)
-- Finds venues with zero scheduled bookings (e.g., V-CAMPUS).
-- -----------------------------------------------------------------------------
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

-- -----------------------------------------------------------------------------
-- 3. The "Silent Inner Join" Trap Demonstration
-- Version A (Flawed): Filtering outer-joined column in WHERE drops NULL rows,
--                     converting the LEFT JOIN into an effective INNER JOIN.
-- -----------------------------------------------------------------------------
SELECT
    v.venue_code,
    v.venue_name,
    e.event_title,
    b.booking_id,
    bs.session_code,
    bs.ticket_category,
    bs.ticket_price
FROM venues v
LEFT JOIN events e
    ON v.venue_code = e.venue_code
LEFT JOIN bookings b
    ON e.event_id = b.event_id
LEFT JOIN booking_sessions bs
    ON b.booking_id = bs.booking_id
WHERE bs.ticket_category = 'VIP'
ORDER BY v.venue_code, b.booking_id, bs.session_code;

-- -----------------------------------------------------------------------------
-- Version B (Correct): Placing the VIP filter inside the ON clause preserves all
--                      venues (including V-CAMPUS and non-VIP venues) with NULLs.
-- -----------------------------------------------------------------------------
SELECT
    v.venue_code,
    v.venue_name,
    e.event_title,
    b.booking_id,
    bs.session_code,
    bs.ticket_category,
    bs.ticket_price
FROM venues v
LEFT JOIN events e
    ON v.venue_code = e.venue_code
LEFT JOIN bookings b
    ON e.event_id = b.event_id
LEFT JOIN booking_sessions bs
    ON b.booking_id = bs.booking_id
   AND bs.ticket_category = 'VIP'
ORDER BY v.venue_code, b.booking_id, bs.session_code;
