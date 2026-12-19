SELECT r.reservation_id, m.first || ' ' || m.last AS member_name, v.model, r.plate_number,
       z.zone_name, r.spot_no, r.start_time, r.end_time, r.status
FROM reservation r
JOIN member m       ON r.member_id = m.member_id
JOIN vehicle v      ON r.plate_number = v.plate_number
JOIN parking_zone z ON r.zone_id = z.zone_id;

SELECT z.zone_name, COUNT(p.payment_id) AS paid_reservations, SUM(p.amount) AS total_income
FROM payment p
JOIN reservation r  ON p.reservation_id = r.reservation_id
JOIN parking_zone z ON r.zone_id = z.zone_id
GROUP BY z.zone_name;

SELECT vi.violation_id, vi.reason, vi.fine_amount, vi.violation_time, v.plate_number,
       m.first || ' ' || m.last AS owner, m.phone
FROM violation vi
JOIN vehicle v ON vi.plate_number = v.plate_number
JOIN member m  ON v.member_id = m.member_id
WHERE vi.status = 'Unpaid';

SELECT m.member_id, m.first || ' ' || m.last AS member_name, m.phone, COUNT(v.plate_number) AS vehicles
FROM member m
JOIN vehicle v ON m.member_id = v.member_id
GROUP BY m.member_id, m.first, m.last, m.phone
HAVING COUNT(v.plate_number) > 1;

SELECT p.permit_no, p.type, p.plate_number, p.start_date, p.end_date,
       LISTAGG(z.zone_name, ', ') WITHIN GROUP (ORDER BY z.zone_name) AS allowed_zones
FROM permit p
JOIN permit_zone pz ON p.permit_no = pz.permit_no
JOIN parking_zone z ON pz.zone_id = z.zone_id
WHERE p.status = 'Active'
GROUP BY p.permit_no, p.type, p.plate_number, p.start_date, p.end_date;

SELECT v.plate_number, v.model, v.type, m.first || ' ' || m.last AS owner
FROM vehicle v
JOIN member m ON v.member_id = m.member_id
WHERE v.plate_number NOT IN (SELECT plate_number FROM violation);

SELECT o.name, o.badge_no, COUNT(vi.violation_id) AS violations_issued, NVL(SUM(vi.fine_amount), 0) AS total_fines
FROM officer o
LEFT JOIN violation vi ON o.officer_id = vi.officer_id
GROUP BY o.name, o.badge_no;
