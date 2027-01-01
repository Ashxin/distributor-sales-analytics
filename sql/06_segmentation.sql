-- 06_segmentation.sql
-- 10a RFM scores per client (1 = worst, 5 = best, each measure independently ranked)
WITH recency AS (
    SELECT client_id,
           DATE '2026-10-31' - MAX(bill_date) AS days_since_last_bill
    FROM bills
    GROUP BY client_id
),
freq_monetary AS (
    SELECT client_id,
           COUNT(*)         AS bills,
           SUM(bill_amount) AS revenue
    FROM bills
    GROUP BY client_id
)
SELECT r.client_id,
       r.days_since_last_bill,
       fm.bills,
       fm.revenue,
       NTILE(5) OVER (ORDER BY r.days_since_last_bill DESC, r.client_id) AS r_score,
       NTILE(5) OVER (ORDER BY fm.bills ASC, r.client_id)                AS f_score,
       NTILE(5) OVER (ORDER BY fm.revenue ASC, r.client_id)               AS m_score
FROM recency r
JOIN freq_monetary fm ON fm.client_id = r.client_id
ORDER BY r.client_id;


-- 10b named segments, built on top of 10a
WITH recency AS (
    SELECT client_id,
           DATE '2026-10-31' - MAX(bill_date) AS days_since_last_bill
    FROM bills
    GROUP BY client_id
),
freq_monetary AS (
    SELECT client_id,
           COUNT(*)         AS bills,
           SUM(bill_amount) AS revenue
    FROM bills
    GROUP BY client_id
),
rfm AS (
    SELECT r.client_id,
           NTILE(5) OVER (ORDER BY r.days_since_last_bill DESC, r.client_id) AS r_score,
           NTILE(5) OVER (ORDER BY fm.bills ASC, r.client_id)                AS f_score,
           NTILE(5) OVER (ORDER BY fm.revenue ASC, r.client_id)              AS m_score
    FROM recency r
    JOIN freq_monetary fm ON fm.client_id = r.client_id
)
SELECT client_id, r_score, f_score, m_score,
       CASE
           WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4 THEN 'Champions'
           WHEN r_score <= 2 AND (f_score >= 4 OR m_score >= 4) THEN 'At Risk'
           WHEN r_score >= 4 AND f_score <= 2                   THEN 'New / Occasional'
           WHEN r_score <= 2 AND f_score <= 2 AND m_score <= 2  THEN 'Dormant'
           ELSE 'Steady'
       END AS segment
FROM rfm
ORDER BY client_id;


-- 06_segmentation.sql
-- RFM segmentation (synthetic data)
-- As-of date: 2026-10-31 (last date in the data).

-- 10a RFM scores per client (1 = worst, 5 = best, each measure independently ranked)
WITH recency AS (
    SELECT client_id,
           DATE '2026-10-31' - MAX(bill_date) AS days_since_last_bill
    FROM bills
    GROUP BY client_id
),
freq_monetary AS (
    SELECT client_id,
           COUNT(*)         AS bills,
           SUM(bill_amount) AS revenue
    FROM bills
    GROUP BY client_id
)
SELECT r.client_id,
       r.days_since_last_bill,
       fm.bills,
       fm.revenue,
       NTILE(5) OVER (ORDER BY r.days_since_last_bill DESC, r.client_id) AS r_score,
       NTILE(5) OVER (ORDER BY fm.bills ASC, r.client_id)                AS f_score,
       NTILE(5) OVER (ORDER BY fm.revenue ASC, r.client_id)              AS m_score
FROM recency r
JOIN freq_monetary fm ON fm.client_id = r.client_id
ORDER BY r.client_id;

-- 10b named segments, built on top of 10a
WITH recency AS (
    SELECT client_id,
           DATE '2026-10-31' - MAX(bill_date) AS days_since_last_bill
    FROM bills
    GROUP BY client_id
),
freq_monetary AS (
    SELECT client_id,
           COUNT(*)         AS bills,
           SUM(bill_amount) AS revenue
    FROM bills
    GROUP BY client_id
),
rfm AS (
    SELECT r.client_id,
           NTILE(5) OVER (ORDER BY r.days_since_last_bill DESC, r.client_id) AS r_score,
           NTILE(5) OVER (ORDER BY fm.bills ASC, r.client_id)                AS f_score,
           NTILE(5) OVER (ORDER BY fm.revenue ASC, r.client_id)              AS m_score
    FROM recency r
    JOIN freq_monetary fm ON fm.client_id = r.client_id
)
SELECT client_id, r_score, f_score, m_score,
       CASE
           WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4       THEN 'Champions'
           WHEN r_score <= 2 AND (f_score >= 4 OR m_score >= 4)      THEN 'At Risk'
           WHEN r_score >= 4 AND f_score <= 2                        THEN 'New / Occasional'
           WHEN r_score <= 2 AND f_score <= 2 AND m_score <= 2       THEN 'Dormant'
           ELSE 'Steady'
       END AS segment
FROM rfm
ORDER BY client_id;

-- segment counts
WITH recency AS (
    SELECT client_id,
           DATE '2026-10-31' - MAX(bill_date) AS days_since_last_bill
    FROM bills
    GROUP BY client_id
),
freq_monetary AS (
    SELECT client_id,
           COUNT(*)         AS bills,
           SUM(bill_amount) AS revenue
    FROM bills
    GROUP BY client_id
),
rfm AS (
    SELECT r.client_id,
           NTILE(5) OVER (ORDER BY r.days_since_last_bill DESC, r.client_id) AS r_score,
           NTILE(5) OVER (ORDER BY fm.bills ASC, r.client_id)                AS f_score,
           NTILE(5) OVER (ORDER BY fm.revenue ASC, r.client_id)              AS m_score
    FROM recency r
    JOIN freq_monetary fm ON fm.client_id = r.client_id
),
segmented AS (
    SELECT client_id,
           CASE
               WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4       THEN 'Champions'
               WHEN r_score <= 2 AND (f_score >= 4 OR m_score >= 4)      THEN 'At Risk'
               WHEN r_score >= 4 AND f_score <= 2                        THEN 'New / Occasional'
               WHEN r_score <= 2 AND f_score <= 2 AND m_score <= 2       THEN 'Dormant'
               ELSE 'Steady'
           END AS segment
    FROM rfm
)
SELECT segment, COUNT(*) AS clients
FROM segmented
GROUP BY segment
ORDER BY clients DESC;