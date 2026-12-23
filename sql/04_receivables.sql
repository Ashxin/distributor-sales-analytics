-- 04_receivables.sql
-- Receivables aging with FIFO allocation of payments (synthetic data)
-- Assumption: each client's total payments settle the oldest bills first.
-- As-of date: 2026-10-31 (last date in the data).

-- 8a total paid per client
SELECT client_id,
       SUM(pay_amount) AS total_paid,
       COUNT(*)        AS payments
FROM payments
GROUP BY client_id
ORDER BY client_id;

-- 8b running billed total per bill (oldest first, per client)
SELECT bill_id, client_id, bill_date, bill_amount,
       SUM(bill_amount) OVER (
           PARTITION BY client_id
           ORDER BY bill_date, bill_id
           ROWS UNBOUNDED PRECEDING
       ) AS running_billed
FROM bills
ORDER BY client_id, bill_date, bill_id;

-- 8c unpaid amount per bill (FIFO shortcut)
WITH paid AS (
    SELECT client_id, SUM(pay_amount) AS total_paid
    FROM payments
    GROUP BY client_id
),
run AS (
    SELECT bill_id, client_id, bill_date, bill_amount,
           SUM(bill_amount) OVER (PARTITION BY client_id
               ORDER BY bill_date, bill_id ROWS UNBOUNDED PRECEDING) AS running_billed
    FROM bills
)
SELECT r.bill_id, r.client_id, r.bill_date, r.bill_amount, r.running_billed,
       COALESCE(p.total_paid, 0) AS total_paid,
       LEAST(r.bill_amount,
             GREATEST(0, r.running_billed - COALESCE(p.total_paid, 0))) AS unpaid
FROM run r
LEFT JOIN paid p ON p.client_id = r.client_id
ORDER BY r.client_id, r.bill_date, r.bill_id;

-- 8d aging buckets as of 2026-10-31
WITH paid AS (
    SELECT client_id, SUM(pay_amount) AS total_paid
    FROM payments
    GROUP BY client_id
),
run AS (
    SELECT bill_id, client_id, bill_date, bill_amount,
           SUM(bill_amount) OVER (PARTITION BY client_id
               ORDER BY bill_date, bill_id ROWS UNBOUNDED PRECEDING) AS running_billed
    FROM bills
),
fifo AS (
    SELECT r.bill_id, r.client_id, r.bill_date, c.payment_terms_days,
           LEAST(r.bill_amount,
                 GREATEST(0, r.running_billed - COALESCE(p.total_paid, 0))) AS unpaid
    FROM run r
    JOIN clients c ON c.client_id = r.client_id
    LEFT JOIN paid p ON p.client_id = r.client_id
),
aged AS (
    SELECT *,
           DATE '2026-10-31' - (bill_date + payment_terms_days) AS days_overdue
    FROM fifo
    WHERE unpaid > 0
)
SELECT CASE WHEN days_overdue <= 0  THEN 'Not yet due'
            WHEN days_overdue <= 30 THEN '1-30'
            WHEN days_overdue <= 60 THEN '31-60'
            WHEN days_overdue <= 90 THEN '61-90'
            ELSE '90+' END AS bucket,
       COUNT(*)    AS bills,
       SUM(unpaid) AS unpaid
FROM aged
GROUP BY 1
ORDER BY MIN(days_overdue);

-- 8e overdue amount per client as of 2026-10-31
WITH paid AS (
    SELECT client_id, SUM(pay_amount) AS total_paid
    FROM payments
    GROUP BY client_id
),
run AS (
    SELECT bill_id, client_id, bill_date, bill_amount,
           SUM(bill_amount) OVER (PARTITION BY client_id
               ORDER BY bill_date, bill_id ROWS UNBOUNDED PRECEDING) AS running_billed
    FROM bills
),
fifo AS (
    SELECT r.bill_id, r.client_id, r.bill_date, c.payment_terms_days,
           LEAST(r.bill_amount,
                 GREATEST(0, r.running_billed - COALESCE(p.total_paid, 0))) AS unpaid
    FROM run r
    JOIN clients c ON c.client_id = r.client_id
    LEFT JOIN paid p ON p.client_id = r.client_id
),
aged AS (
    SELECT *,
           DATE '2026-10-31' - (bill_date + payment_terms_days) AS days_overdue
    FROM fifo
    WHERE unpaid > 0
),
per_client AS (
    SELECT client_id,
           COUNT(*)           AS overdue_bills,
           SUM(unpaid)        AS overdue_amount,
           MAX(days_overdue)  AS oldest_days_overdue
    FROM aged
    WHERE days_overdue > 0
    GROUP BY client_id
)
SELECT client_id, overdue_bills, overdue_amount, oldest_days_overdue,
       ROUND(100.0 * overdue_amount / SUM(overdue_amount) OVER (), 1) AS pct_of_overdue,
       ROUND(100.0 * SUM(overdue_amount) OVER (ORDER BY overdue_amount DESC
                                               ROWS UNBOUNDED PRECEDING)
                   / SUM(overdue_amount) OVER (), 1)                  AS cumulative_pct
FROM per_client
ORDER BY overdue_amount DESC;