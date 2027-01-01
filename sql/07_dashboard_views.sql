-- 07_dashboard_views.sql
-- Client segments (RFM), as-of 2026-10-31
CREATE OR REPLACE VIEW v_client_segments AS
WITH base AS (
    SELECT client_id,
           DATE '2026-10-31' - MAX(bill_date) AS days_since_last_bill,
           COUNT(*)         AS bills,
           SUM(bill_amount) AS revenue
    FROM bills
    GROUP BY client_id
),
rfm AS (
    SELECT *,
           NTILE(5) OVER (ORDER BY days_since_last_bill DESC, client_id) AS r_score,
           NTILE(5) OVER (ORDER BY bills, client_id)                     AS f_score,
           NTILE(5) OVER (ORDER BY revenue, client_id)                   AS m_score
    FROM base
)
SELECT *,
       CASE
           WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4  THEN 'Champions'
           WHEN r_score <= 2 AND (f_score >= 4 OR m_score >= 4) THEN 'At Risk'
           WHEN r_score >= 4 AND f_score <= 2                   THEN 'New / Occasional'
           WHEN r_score <= 2 AND f_score <= 2 AND m_score <= 2  THEN 'Dormant'
           ELSE 'Steady'
       END AS segment
FROM rfm;

-- Reorder status per client, as-of 2026-10-31 (same logic as 9c)
CREATE OR REPLACE VIEW v_client_reorder AS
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
       CASE WHEN gap_count >= 5 AND days_since_last_bill > 2 * avg_gap_days
            THEN TRUE ELSE FALSE END AS overdue_for_reorder
FROM summary;

-- Unpaid bills with aging bucket, FIFO, as-of 2026-10-31 (same logic as 8d)
CREATE OR REPLACE VIEW v_receivables AS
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
SELECT bill_id, client_id, bill_date, unpaid, days_overdue,
       CASE WHEN days_overdue <= 0  THEN 'Not yet due'
            WHEN days_overdue <= 30 THEN '1-30'
            WHEN days_overdue <= 60 THEN '31-60'
            WHEN days_overdue <= 90 THEN '61-90'
            ELSE '90+' END AS bucket,
       CASE WHEN days_overdue <= 0  THEN 1
            WHEN days_overdue <= 30 THEN 2
            WHEN days_overdue <= 60 THEN 3
            WHEN days_overdue <= 90 THEN 4
            ELSE 5 END AS bucket_order
FROM aged;