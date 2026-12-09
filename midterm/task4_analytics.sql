-- =============================================================================
-- INFOMAN1 — Midterm Practical Assessment
-- Task 4: Filtering, Functions & Aggregate Analytics (Weeks 7–8)
-- Database: eventhub_midterm
-- Student: Geoff Benedict P. Cariño (2511028)
-- =============================================================================

USE eventhub_midterm;

-- -----------------------------------------------------------------------------
-- Query 1: Compound Logical Filtering with Explicit Operator Precedence (Week 7)
-- Bookings between 2025-04-10 and 2025-04-20 AND (VIP OR price > 500.00)
-- -----------------------------------------------------------------------------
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

-- Output:
-- +------------+--------------+--------------+-----------------+--------------+----------------+
-- | booking_id | session_code | booking_date | ticket_category | ticket_price | tickets_booked |
-- +------------+--------------+--------------+-----------------+--------------+----------------+
-- |        101 | SESS-A1      | 2025-04-10   | Standard        |       550.00 |              4 |
-- |        101 | SESS-A2      | 2025-04-10   | VIP             |      1320.00 |              2 |
-- |        105 | SESS-D1      | 2025-04-20   | VIP             |      1650.00 |              1 |
-- +------------+--------------+--------------+-----------------+--------------+----------------+

-- -----------------------------------------------------------------------------
-- Query 2: Text & Date Scalar Functions (Week 7)
-- Organizer contact card via CONCAT() and days elapsed to '2025-05-01' via DATEDIFF()
-- -----------------------------------------------------------------------------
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

-- Output:
-- +------------+-----------------------------+-------------------------------------------------+--------------+------------------------+
-- | booking_id | event_title                 | contact_card                                    | booking_date | days_elapsed_to_may_01 |
-- +------------+-----------------------------+-------------------------------------------------+--------------+------------------------+
-- |        101 | Modern Web & DB Summit      | Tech Forward PH <info@techforward.ph>           | 2025-04-10   |                     21 |
-- |        102 | Urban Ecology Seminar       | Green Earth Initiative <contact@greenearth.org> | 2025-04-12   |                     19 |
-- |        103 | AI & Cloud Infrastructure   | Innovate Campus Lab <lead@innovatecampus.edu>   | 2025-04-15   |                     16 |
-- |        104 | Community Climate Action    | Green Earth Initiative <contact@greenearth.org> | 2025-04-18   |                     13 |
-- |        105 | Health Informatics 2025     | Digital Health Alliance <care@digitalhealth.ph> | 2025-04-20   |                     11 |
-- |        106 | Telemedicine Implementation | Digital Health Alliance <care@digitalhealth.ph> | 2025-04-22   |                      9 |
-- +------------+-----------------------------+-------------------------------------------------+--------------+------------------------+

-- -----------------------------------------------------------------------------
-- Query 3: Pattern Matching with LIKE Wildcards (Week 8)
-- Venues in cities ending with 'City' or starting with 'M'
-- -----------------------------------------------------------------------------
SELECT
    venue_code,
    venue_name,
    venue_city,
    venue_capacity
FROM venues
WHERE venue_city LIKE '%City'
   OR venue_city LIKE 'M%'
ORDER BY venue_city, venue_code;

-- Output:
-- +------------+-------------------------+-------------+----------------+
-- | venue_code | venue_name              | venue_city  | venue_capacity |
-- +------------+-------------------------+-------------+----------------+
-- | V-BAY      | Bayview Convention Hall | Manila      |            150 |
-- | V-CAMPUS   | University Amphitheater | Quezon City |            500 |
-- | V-METRO    | Metro Tech Auditorium   | Quezon City |            300 |
-- +------------+-------------------------+-------------+----------------+

-- -----------------------------------------------------------------------------
-- Query 4: Multi-Row Aggregation, GROUP BY, and HAVING (Week 8)
-- Total tickets booked & gross revenue by ticket category (min 5 tickets booked)
-- -----------------------------------------------------------------------------
SELECT
    ticket_category,
    SUM(tickets_booked) AS total_tickets_booked,
    SUM(tickets_booked * ticket_price) AS gross_revenue
FROM booking_sessions
GROUP BY ticket_category
HAVING SUM(tickets_booked) >= 5
ORDER BY gross_revenue DESC;

-- Output:
-- +-----------------+----------------------+---------------+
-- | ticket_category | total_tickets_booked | gross_revenue |
-- +-----------------+----------------------+---------------+
-- | Standard        |                   18 |       8960.00 |
-- | Student         |                   10 |       2500.00 |
-- +-----------------+----------------------+---------------+
