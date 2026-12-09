-- =============================================================================
-- INFOMAN1 — Midterm Practical Assessment
-- Task 2: DDL Implementation with Constraints (3NF Normalized Schema)
-- Database: eventhub_midterm
-- Student: Geoff Benedict P. Cariño (2511028)
-- =============================================================================

CREATE DATABASE IF NOT EXISTS eventhub_midterm
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_0900_ai_ci;

USE eventhub_midterm;

-- Drop normalized tables in reverse foreign-key order so this DDL script is
-- safely re-runnable without disturbing the unnormalized event_booking_flat seed.
DROP TABLE IF EXISTS session_speakers;
DROP TABLE IF EXISTS speakers;
DROP TABLE IF EXISTS booking_sessions;
DROP TABLE IF EXISTS bookings;
DROP TABLE IF EXISTS events;
DROP TABLE IF EXISTS venues;
DROP TABLE IF EXISTS organizers;

-- -----------------------------------------------------------------------------
-- 1. organizers: Independent organizer entities (3NF)
-- -----------------------------------------------------------------------------
CREATE TABLE organizers (
    organizer_id    INT           NOT NULL AUTO_INCREMENT,
    organizer_name  VARCHAR(100)  NOT NULL,
    organizer_email VARCHAR(100)  NOT NULL,
    PRIMARY KEY (organizer_id),
    CONSTRAINT uq_organizers_email UNIQUE (organizer_email)
) ENGINE=InnoDB;

-- -----------------------------------------------------------------------------
-- 2. venues: Independent partner venue entities (3NF)
-- -----------------------------------------------------------------------------
CREATE TABLE venues (
    venue_code     VARCHAR(20)   NOT NULL,
    venue_name     VARCHAR(100)  NOT NULL,
    venue_city     VARCHAR(50)   NOT NULL,
    venue_capacity INT           NOT NULL,
    PRIMARY KEY (venue_code),
    CONSTRAINT chk_venues_capacity CHECK (venue_capacity > 0)
) ENGINE=InnoDB;

-- -----------------------------------------------------------------------------
-- 3. events: Distinct events hosted by an organizer at a venue (3NF)
-- -----------------------------------------------------------------------------
CREATE TABLE events (
    event_id     INT           NOT NULL AUTO_INCREMENT,
    event_title  VARCHAR(150)  NOT NULL,
    organizer_id INT           NOT NULL,
    venue_code   VARCHAR(20)   NOT NULL,
    PRIMARY KEY (event_id),
    CONSTRAINT fk_events_organizer
        FOREIGN KEY (organizer_id) REFERENCES organizers (organizer_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_events_venue
        FOREIGN KEY (venue_code) REFERENCES venues (venue_code)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
) ENGINE=InnoDB;

-- -----------------------------------------------------------------------------
-- 4. bookings: Reservation headers tied to an event with default status
-- -----------------------------------------------------------------------------
CREATE TABLE bookings (
    booking_id     INT          NOT NULL,
    event_id       INT          NOT NULL,
    booking_date   DATE         NOT NULL,
    booking_status VARCHAR(20)  NOT NULL DEFAULT 'CONFIRMED',
    PRIMARY KEY (booking_id),
    CONSTRAINT fk_bookings_event
        FOREIGN KEY (event_id) REFERENCES events (event_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT chk_bookings_status
        CHECK (booking_status IN ('CONFIRMED', 'PENDING', 'CANCELLED'))
) ENGINE=InnoDB;

-- -----------------------------------------------------------------------------
-- 5. booking_sessions: Atomic session-level ticket bookings (2NF/3NF)
-- -----------------------------------------------------------------------------
CREATE TABLE booking_sessions (
    session_booking_id INT           NOT NULL AUTO_INCREMENT,
    booking_id         INT           NOT NULL,
    session_code       VARCHAR(20)   NOT NULL,
    ticket_category    VARCHAR(50)   NOT NULL,
    ticket_price       DECIMAL(8,2)  NOT NULL,
    tickets_booked     INT           NOT NULL,
    PRIMARY KEY (session_booking_id),
    CONSTRAINT uq_booking_session UNIQUE (booking_id, session_code),
    CONSTRAINT fk_booking_sessions_booking
        FOREIGN KEY (booking_id) REFERENCES bookings (booking_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT chk_booking_sessions_price CHECK (ticket_price >= 0.00),
    CONSTRAINT chk_booking_sessions_tickets CHECK (tickets_booked > 0)
) ENGINE=InnoDB;

-- -----------------------------------------------------------------------------
-- 6. speakers: Independent speaker entities (1NF/3NF)
-- -----------------------------------------------------------------------------
CREATE TABLE speakers (
    speaker_id   INT           NOT NULL AUTO_INCREMENT,
    speaker_name VARCHAR(100)  NOT NULL,
    PRIMARY KEY (speaker_id),
    CONSTRAINT uq_speakers_name UNIQUE (speaker_name)
) ENGINE=InnoDB;

-- -----------------------------------------------------------------------------
-- 7. session_speakers: Junction table resolving M:N sessions <-> speakers
-- -----------------------------------------------------------------------------
CREATE TABLE session_speakers (
    session_booking_id INT NOT NULL,
    speaker_id         INT NOT NULL,
    PRIMARY KEY (session_booking_id, speaker_id),
    CONSTRAINT fk_session_speakers_session
        FOREIGN KEY (session_booking_id) REFERENCES booking_sessions (session_booking_id)
        ON UPDATE CASCADE
        ON DELETE CASCADE,
    CONSTRAINT fk_session_speakers_speaker
        FOREIGN KEY (speaker_id) REFERENCES speakers (speaker_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
) ENGINE=InnoDB;

-- -----------------------------------------------------------------------------
-- Schema Verification
-- -----------------------------------------------------------------------------
SHOW TABLES;

DESCRIBE organizers;
DESCRIBE venues;
DESCRIBE events;
DESCRIBE bookings;
DESCRIBE booking_sessions;
DESCRIBE speakers;
DESCRIBE session_speakers;
