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