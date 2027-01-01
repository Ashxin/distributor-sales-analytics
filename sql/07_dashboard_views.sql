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