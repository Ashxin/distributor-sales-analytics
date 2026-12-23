-- 9a gap in days between consecutive bills, per client
SELECT client_id, bill_date,
       bill_date - LAG(bill_date) OVER (
           PARTITION BY client_id
           ORDER BY bill_date
       ) AS gap_days
FROM bills
ORDER BY client_id, bill_date;

-- 9b average gap and most recent gap, per client
WITH gaps AS (
    SELECT client_id, bill_date,
           bill_date - LAG(bill_date) OVER (
               PARTITION BY client_id ORDER BY bill_date
           ) AS gap_days
    FROM bills
)
SELECT client_id,
       ROUND(AVG(gap_days), 1)                                   AS avg_gap_days,
       MAX(bill_date)                                            AS last_bill_date,
       DATE '2026-10-31' - MAX(bill_date)                        AS days_since_last_bill
FROM gaps
GROUP BY client_id
ORDER BY client_id;

-- 9c flag clients overdue for reorder
WITH gaps AS (
    SELECT client_id, bill_date,
           bill_date - LAG(bill_date) OVER (
               PARTITION BY client_id ORDER BY bill_date
           ) AS gap_days
    FROM bills
),
summary AS (
    SELECT client_id,
           ROUND(AVG(gap_days), 1)            AS avg_gap_days,
           COUNT(gap_days)                    AS gap_count,
           MAX(bill_date)                     AS last_bill_date,
           DATE '2026-10-31' - MAX(bill_date) AS days_since_last_bill
    FROM gaps
    GROUP BY client_id
)
SELECT client_id, avg_gap_days, gap_count, last_bill_date, days_since_last_bill,
       ROUND(days_since_last_bill / avg_gap_days, 1) AS ratio,
       CASE WHEN days_since_last_bill > 2 * avg_gap_days THEN TRUE ELSE FALSE END AS overdue_for_reorder
FROM summary
ORDER BY ratio DESC;