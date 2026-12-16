-- 03_seasonality.sql
-- Seasonality of revenue. Dummy data runs Apr 2025 to Oct 2026,
-- so shape is measured on FY 2025-26 only and YoY on Apr-Oct only.

-- 7a monthly revenue
CREATE OR REPLACE VIEW monthly AS
SELECT DATE_TRUNC('month', bill_date)::date AS month,
       SUM(bill_amount) AS revenue
FROM bills
GROUP BY 1;

-- 7b month-over-month change
SELECT month, revenue,
       LAG(revenue) OVER (ORDER BY month) AS prev_month,
       ROUND(100.0 * (revenue - LAG(revenue) OVER (ORDER BY month))
             / LAG(revenue) OVER (ORDER BY month), 1) AS mom_pct
FROM monthly;

-- 7c share of the year by month, FY 2025-26 only
SELECT month, revenue,
       ROUND(100.0 * revenue / SUM(revenue) OVER (), 1) AS pct_of_year
FROM monthly
WHERE month BETWEEN '2025-04-01' AND '2026-03-01'
ORDER BY month;

-- 7d peak-to-average ratio and May-July share, FY 2025-26 only
WITH fy AS (
  SELECT * FROM monthly
  WHERE month BETWEEN '2025-04-01' AND '2026-03-01'
)
SELECT ROUND(MAX(revenue) / AVG(revenue), 2) AS peak_to_avg,
       ROUND(100.0 * SUM(revenue) FILTER (WHERE EXTRACT(MONTH FROM month) IN (5,6,7))
             / SUM(revenue), 1) AS may_jul_pct
FROM fy;

-- 7e like-for-like: Apr-Oct 2026 vs Apr-Oct 2025
SELECT
  SUM(revenue) FILTER (WHERE EXTRACT(YEAR FROM month) = 2025) AS apr_oct_2025,
  SUM(revenue) FILTER (WHERE EXTRACT(YEAR FROM month) = 2026) AS apr_oct_2026,
  ROUND(100.0 * (
      SUM(revenue) FILTER (WHERE EXTRACT(YEAR FROM month) = 2026)
    - SUM(revenue) FILTER (WHERE EXTRACT(YEAR FROM month) = 2025)
  ) / SUM(revenue) FILTER (WHERE EXTRACT(YEAR FROM month) = 2025), 1) AS change_pct
FROM monthly
WHERE EXTRACT(MONTH FROM month) BETWEEN 4 AND 10;