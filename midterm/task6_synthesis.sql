-- =============================================================================
-- INFOMAN1 — Midterm Practical Assessment
-- Task 6: Schema Evolution & Cross-Week Synthesis (Weeks 7–11)
-- Database: eventhub_midterm
-- Student: Geoff Benedict P. Cariño (2511028)
-- =============================================================================

USE eventhub_midterm;

-- -----------------------------------------------------------------------------
-- 1. Schema Evolution (Week 10): Add venue_status with DEFAULT and CHECK
-- -----------------------------------------------------------------------------
ALTER TABLE venues
    ADD COLUMN venue_status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',
    ADD CONSTRAINT chk_venues_status
        CHECK (venue_status IN ('ACTIVE', 'RENOVATION', 'INACTIVE'));

DESCRIBE venues;

-- -----------------------------------------------------------------------------
-- 2. Safe Primary-Key UPDATE (Week 10): Set V-PARK to RENOVATION
-- -----------------------------------------------------------------------------
-- Preview target row
SELECT venue_code, venue_name, venue_status
FROM venues
WHERE venue_code = 'V-PARK';

-- Execute targeted primary-key UPDATE
UPDATE venues
SET venue_status = 'RENOVATION'
WHERE venue_code = 'V-PARK';

-- Verify updated venue statuses
SELECT venue_code, venue_name, venue_city, venue_capacity, venue_status
FROM venues
ORDER BY venue_code;

-- -----------------------------------------------------------------------------
-- 3. Constraint Test (Week 10): Reject Invalid venue_status ('CLOSED')
-- -----------------------------------------------------------------------------
-- Executed separately to confirm chk_venues_status blocks invalid values;
-- kept commented below so this script executes cleanly end-to-end.
--
-- UPDATE venues
-- SET venue_status = 'CLOSED'
-- WHERE venue_code = 'V-METRO';
--
-- MySQL Error Message Received:
-- ERROR 3819 (HY000): Check constraint 'chk_venues_status' is violated.

-- -----------------------------------------------------------------------------
-- 4. Integrated Analytical Report (Weeks 7, 8, 9)
-- Active venues with avg ticket price > 300.00, ordered by total_revenue DESC
-- -----------------------------------------------------------------------------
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
