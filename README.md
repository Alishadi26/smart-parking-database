<p align="center"><img src="logo.png" width="110" alt="Smart Parking System logo"></p>

<h1 align="center">Smart Parking Permit &amp; Reservation System</h1>

<p align="center">An Oracle database with an Oracle APEX web app for managing parking members, vehicles, permits, reservations, entry/exit logs, violations and payments.<br>
CIS2101 Database Systems · Arab Academy for Science, Technology &amp; Maritime Transport (AAST)</p>

---

## The problem

Parking in Cairo is still mostly informal: there is no record of who parked where or for how long, the same spot can be promised to two drivers, and fines are rarely followed up. This project models one organisation that runs parking zones, sells permits, takes reservations, records entries and exits, and has officers who issue fines, all in one relational database.

## What's inside

| Folder | Contents |
|---|---|
| `sql/` | Table definitions, sample data, the 7 reports and the PL/SQL triggers and procedures |
| `diagrams/` | Rough ERD, final ERD (Chen notation) and relational mapping |
| `screenshots/` | The Oracle APEX application and the report pages |
| `docs/` | Full project documentation (PDF) |
| `presentation/` | Presentation slides (PDF) |

## Database design

**11 tables:** `MEMBER`, `VEHICLE`, `PARKING_ZONE`, `PARKING_SPOT` (weak entity, key = zone + spot), `OFFICER`, `PERMIT`, `PERMIT_ZONE` (many-to-many bridge), `RESERVATION`, `ENTRY_EXIT_LOG`, `VIOLATION`, `PAYMENT`.

<p align="center"><img src="diagrams/Final_ERD.png" width="700" alt="Final ERD"></p>

- Normalized to **3NF**: the hourly rate lives only in `PARKING_ZONE`, and the reservation fee is computed by a function instead of being stored.
- Constraints: `PRIMARY KEY`, `FOREIGN KEY`, `NOT NULL`, `UNIQUE`, `CHECK` and `DEFAULT`, including a `CHECK` that makes every payment pay for exactly one reservation, permit or fine.
- **754 rows** of realistic sample data (50 members, 73 vehicles, 136 reservations, 175 payments…).

## Business rules enforced in the database

| Object | What it does |
|---|---|
| 8 sequences + ID triggers | Fill every primary key automatically |
| `trg_reservation_no_overlap` | Rejects two active bookings on the same spot at the same time (ORA-20001) |
| `trg_reservation_rules` | Rejects a booking with a car that belongs to another member (ORA-20002) |
| `fn_reservation_fee` | Hours × the zone's hourly rate |
| `trg_payment_defaults` | Fills payment date, status and amount automatically |
| `trg_payment_marks_fine_paid` | Marks a fine as Paid when it is paid |
| `pr_pay_violation`, `pr_cancel_reservation` | Pay a fine / cancel a booking with clear errors |

## Reports

| # | Report | Uses |
|---|---|---|
| R1 | Reservation details | 4-table join |
| R2 | Income by zone | `GROUP BY`, `COUNT`, `SUM` |
| R3 | Unpaid fines with owner contact | selection + joins |
| R4 | Members with more than one vehicle | `GROUP BY … HAVING` |
| R5 | Active permits and their zones | M:N join, `LISTAGG` |
| R6 | Vehicles with no violations | `NOT IN` subquery |
| R7 | Officer performance | `LEFT JOIN`, `NVL` |

## Oracle APEX application

Dashboard with charts, reservations calendar, master-detail page (members and their vehicles), faceted vehicle search, forms with dropdown lists, interactive reports and grids, and the seven report pages.

<p align="center">
<img src="screenshots/01_dashboard.jpg" width="420" alt="Dashboard">
<img src="screenshots/04_overlap_error.jpg" width="420" alt="Overlap trigger rejecting a booking">
</p>

## Run it yourself

1. Open an Oracle database (e.g. [Oracle FreeSQL](https://freesql.com) or an APEX workspace's SQL Workshop).
2. Run the scripts in order: `01_schema.sql` → `02_sample_data.sql` → `03_more_data.sql` → `05_triggers_procedures.sql`.
3. Run the queries in `04_reports.sql`.

## Team

| Member | Contribution |
|---|---|
| Ali Shadi Mohamed (team leader) | Problem analysis, normalization, SQL and data, reports, PL/SQL, Oracle APEX app, documentation and presentation |
| Youssef Ahmed | Rough ER diagram |
| Mohamed Saif | Final ER diagram |
| Mohammed Khalid | Relational mapping |

Supervised by Eng. Abdelrahman Amin.
