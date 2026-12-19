CREATE TABLE MEMBER (
    Member_id   NUMBER PRIMARY KEY,
    First       VARCHAR2(50),
    Last        VARCHAR2(50),
    Phone       VARCHAR2(20),
    Email       VARCHAR2(100)
);

CREATE TABLE VEHICLE (
    Plate_number VARCHAR2(20) PRIMARY KEY,
    Model        VARCHAR2(50),
    Type         VARCHAR2(30),
    Member_id    NUMBER NOT NULL REFERENCES MEMBER(Member_id)
);

CREATE TABLE PARKING_ZONE (
    Zone_id     NUMBER PRIMARY KEY,
    Zone_name   VARCHAR2(50),
    Hourly_rate NUMBER(8,2) CHECK (Hourly_rate >= 0)
);

CREATE TABLE PARKING_SPOT (
    Zone_id   NUMBER REFERENCES PARKING_ZONE(Zone_id),
    Spot_no   NUMBER,
    Spot_type VARCHAR2(30),
    PRIMARY KEY (Zone_id, Spot_no)
);

CREATE TABLE OFFICER (
    Officer_id NUMBER PRIMARY KEY,
    Name       VARCHAR2(100),
    Badge_no   VARCHAR2(20) UNIQUE
);

CREATE TABLE PERMIT (
    Permit_no    NUMBER PRIMARY KEY,
    Type         VARCHAR2(30),
    Start_date   DATE,
    End_date     DATE,
    Status       VARCHAR2(20),
    Fee          NUMBER(10,2) CHECK (Fee >= 0),
    Plate_number VARCHAR2(20) NOT NULL REFERENCES VEHICLE(Plate_number),
    CHECK (End_date >= Start_date)
);

CREATE TABLE PERMIT_ZONE (
    Permit_no NUMBER REFERENCES PERMIT(Permit_no),
    Zone_id   NUMBER REFERENCES PARKING_ZONE(Zone_id),
    PRIMARY KEY (Permit_no, Zone_id)
);

CREATE TABLE RESERVATION (
    Reservation_id NUMBER PRIMARY KEY,
    Start_time     TIMESTAMP,
    End_time       TIMESTAMP,
    Created_at     TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    Status         VARCHAR2(20),
    Member_id      NUMBER NOT NULL REFERENCES MEMBER(Member_id),
    Plate_number   VARCHAR2(20) NOT NULL REFERENCES VEHICLE(Plate_number),
    Zone_id        NUMBER NOT NULL,
    Spot_no        NUMBER NOT NULL,
    CHECK (End_time > Start_time),
    FOREIGN KEY (Zone_id, Spot_no) REFERENCES PARKING_SPOT(Zone_id, Spot_no)
);

CREATE TABLE ENTRY_EXIT_LOG (
    Log_id         NUMBER PRIMARY KEY,
    Entry_time     TIMESTAMP,
    Exit_time      TIMESTAMP,
    Reservation_id NUMBER NOT NULL REFERENCES RESERVATION(Reservation_id),
    CHECK (Exit_time >= Entry_time)
);

CREATE TABLE VIOLATION (
    Violation_id   NUMBER PRIMARY KEY,
    Fine_amount    NUMBER(10,2) CHECK (Fine_amount >= 0),
    Reason         VARCHAR2(200),
    Status         VARCHAR2(20),
    Violation_time TIMESTAMP,
    Location       VARCHAR2(100),
    Plate_number   VARCHAR2(20) NOT NULL REFERENCES VEHICLE(Plate_number),
    Officer_id     NUMBER NOT NULL REFERENCES OFFICER(Officer_id)
);

CREATE TABLE PAYMENT (
    Payment_id     NUMBER PRIMARY KEY,
    Amount         NUMBER(10,2) CHECK (Amount >= 0),
    Payment_date   DATE,
    Method         VARCHAR2(30),
    Status         VARCHAR2(20),
    Reservation_id NUMBER REFERENCES RESERVATION(Reservation_id),
    Permit_no      NUMBER REFERENCES PERMIT(Permit_no),
    Violation_id   NUMBER REFERENCES VIOLATION(Violation_id),
    CHECK (
        (Reservation_id IS NOT NULL AND Permit_no IS NULL AND Violation_id IS NULL) OR
        (Reservation_id IS NULL AND Permit_no IS NOT NULL AND Violation_id IS NULL) OR
        (Reservation_id IS NULL AND Permit_no IS NULL AND Violation_id IS NOT NULL)
    )
);

INSERT INTO MEMBER VALUES (1, 'Ali', 'Shadi', '01000000001', 'ali@example.com');
INSERT INTO VEHICLE VALUES ('ABC123', 'Toyota Corolla', 'Car', 1);
INSERT INTO PARKING_ZONE VALUES (1, 'Zone A', 20);
INSERT INTO PARKING_SPOT VALUES (1, 1, 'Standard');
INSERT INTO OFFICER VALUES (1, 'Ahmed Hassan', 'B101');
INSERT INTO PERMIT VALUES (1, 'Monthly', DATE '2026-11-01', DATE '2026-11-30', 'Active', 500, 'ABC123');
INSERT INTO PERMIT_ZONE VALUES (1, 1);
INSERT INTO RESERVATION VALUES (1, TIMESTAMP '2026-11-21 10:00:00', TIMESTAMP '2026-11-21 12:00:00', TIMESTAMP '2026-11-20 18:00:00', 'Completed', 1, 'ABC123', 1, 1);
INSERT INTO ENTRY_EXIT_LOG VALUES (1, TIMESTAMP '2026-11-21 10:00:00', TIMESTAMP '2026-11-21 12:00:00', 1);
INSERT INTO VIOLATION VALUES (1, 100, 'Parking outside marked space', 'Paid', TIMESTAMP '2026-11-21 11:00:00', 'Zone A', 'ABC123', 1);
INSERT INTO PAYMENT VALUES (1, 40, DATE '2026-11-21', 'Card', 'Paid', 1, NULL, NULL);
INSERT INTO PAYMENT VALUES (2, 500, DATE '2026-11-01', 'Card', 'Paid', NULL, 1, NULL);
INSERT INTO PAYMENT VALUES (3, 100, DATE '2026-11-21', 'Cash', 'Paid', NULL, NULL, 1);
COMMIT;
