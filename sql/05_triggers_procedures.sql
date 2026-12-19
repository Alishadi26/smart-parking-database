CREATE SEQUENCE member_seq START WITH 51;
CREATE SEQUENCE officer_seq START WITH 14;
CREATE SEQUENCE zone_seq START WITH 8;
CREATE SEQUENCE permit_seq START WITH 34;
CREATE SEQUENCE reservation_seq START WITH 137;
CREATE SEQUENCE log_seq START WITH 109;
CREATE SEQUENCE violation_seq START WITH 50;
CREATE SEQUENCE payment_seq START WITH 176;

CREATE OR REPLACE TRIGGER trg_member_id
BEFORE INSERT ON member FOR EACH ROW
BEGIN
  IF :NEW.member_id IS NULL THEN
    :NEW.member_id := member_seq.NEXTVAL;
  END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_officer_id
BEFORE INSERT ON officer FOR EACH ROW
BEGIN
  IF :NEW.officer_id IS NULL THEN
    :NEW.officer_id := officer_seq.NEXTVAL;
  END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_zone_id
BEFORE INSERT ON parking_zone FOR EACH ROW
BEGIN
  IF :NEW.zone_id IS NULL THEN
    :NEW.zone_id := zone_seq.NEXTVAL;
  END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_permit_no
BEFORE INSERT ON permit FOR EACH ROW
BEGIN
  IF :NEW.permit_no IS NULL THEN
    :NEW.permit_no := permit_seq.NEXTVAL;
  END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_log_id
BEFORE INSERT ON entry_exit_log FOR EACH ROW
BEGIN
  IF :NEW.log_id IS NULL THEN
    :NEW.log_id := log_seq.NEXTVAL;
  END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_violation_id
BEFORE INSERT ON violation FOR EACH ROW
BEGIN
  IF :NEW.violation_id IS NULL THEN
    :NEW.violation_id := violation_seq.NEXTVAL;
  END IF;
  IF :NEW.status IS NULL THEN
    :NEW.status := 'Unpaid';
  END IF;
  IF :NEW.violation_time IS NULL THEN
    :NEW.violation_time := SYSTIMESTAMP;
  END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_reservation_rules
BEFORE INSERT OR UPDATE ON reservation FOR EACH ROW
DECLARE
  v_owner vehicle.member_id%TYPE;
BEGIN
  IF INSERTING AND :NEW.reservation_id IS NULL THEN
    :NEW.reservation_id := reservation_seq.NEXTVAL;
  END IF;
  IF :NEW.status IS NULL THEN
    :NEW.status := 'Active';
  END IF;
  SELECT member_id INTO v_owner FROM vehicle WHERE plate_number = :NEW.plate_number;
  IF v_owner <> :NEW.member_id THEN
    RAISE_APPLICATION_ERROR(-20002, 'This vehicle does not belong to the selected member.');
  END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_reservation_no_overlap
AFTER INSERT OR UPDATE ON reservation
DECLARE
  v_count NUMBER;
BEGIN
  SELECT COUNT(*) INTO v_count
  FROM reservation a
  JOIN reservation b
    ON a.zone_id = b.zone_id
   AND a.spot_no = b.spot_no
   AND a.reservation_id < b.reservation_id
  WHERE a.status <> 'Cancelled'
    AND b.status <> 'Cancelled'
    AND a.start_time < b.end_time
    AND b.start_time < a.end_time;
  IF v_count > 0 THEN
    RAISE_APPLICATION_ERROR(-20001, 'This parking spot is already reserved during that time.');
  END IF;
END;
/

CREATE OR REPLACE FUNCTION fn_reservation_fee (p_reservation_id IN NUMBER)
RETURN NUMBER
IS
  v_fee NUMBER;
BEGIN
  SELECT ROUND((CAST(r.end_time AS DATE) - CAST(r.start_time AS DATE)) * 24 * z.hourly_rate, 2)
  INTO v_fee
  FROM reservation r
  JOIN parking_zone z ON z.zone_id = r.zone_id
  WHERE r.reservation_id = p_reservation_id;
  RETURN v_fee;
END;
/

CREATE OR REPLACE TRIGGER trg_payment_defaults
BEFORE INSERT ON payment FOR EACH ROW
BEGIN
  IF :NEW.payment_id IS NULL THEN
    :NEW.payment_id := payment_seq.NEXTVAL;
  END IF;
  IF :NEW.payment_date IS NULL THEN
    :NEW.payment_date := SYSDATE;
  END IF;
  IF :NEW.status IS NULL THEN
    :NEW.status := 'Paid';
  END IF;
  IF :NEW.amount IS NULL THEN
    IF :NEW.reservation_id IS NOT NULL THEN
      :NEW.amount := fn_reservation_fee(:NEW.reservation_id);
    ELSIF :NEW.permit_no IS NOT NULL THEN
      SELECT fee INTO :NEW.amount FROM permit WHERE permit_no = :NEW.permit_no;
    ELSIF :NEW.violation_id IS NOT NULL THEN
      SELECT fine_amount INTO :NEW.amount FROM violation WHERE violation_id = :NEW.violation_id;
    END IF;
  END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_payment_marks_fine_paid
AFTER INSERT ON payment FOR EACH ROW
BEGIN
  IF :NEW.violation_id IS NOT NULL AND :NEW.status = 'Paid' THEN
    UPDATE violation SET status = 'Paid' WHERE violation_id = :NEW.violation_id;
  END IF;
END;
/

CREATE OR REPLACE PROCEDURE pr_pay_violation (
  p_violation_id IN NUMBER,
  p_method       IN VARCHAR2 DEFAULT 'Cash'
)
IS
  v_status violation.status%TYPE;
BEGIN
  SELECT status INTO v_status FROM violation WHERE violation_id = p_violation_id;
  IF v_status = 'Paid' THEN
    RAISE_APPLICATION_ERROR(-20003, 'This fine has already been paid.');
  END IF;
  INSERT INTO payment (method, status, violation_id)
  VALUES (p_method, 'Paid', p_violation_id);
END;
/

CREATE OR REPLACE PROCEDURE pr_cancel_reservation (p_reservation_id IN NUMBER)
IS
  v_status reservation.status%TYPE;
BEGIN
  SELECT status INTO v_status FROM reservation WHERE reservation_id = p_reservation_id;
  IF v_status <> 'Active' THEN
    RAISE_APPLICATION_ERROR(-20004, 'Only active reservations can be cancelled.');
  END IF;
  UPDATE reservation SET status = 'Cancelled' WHERE reservation_id = p_reservation_id;
END;
/
