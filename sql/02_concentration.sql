-- 02_concentration.sql
-- Q1: revenue concentration (synthetic data)

-- 6a: revenue, rank and share of total per client
WITH client_revenue AS (
    SELECT client_id,
           SUM(bill_amount) AS revenue,
           COUNT(*)         AS bills
    FROM bills
    GROUP BY client_id
)
SELECT client_id, revenue, bills,
       RANK() OVER (ORDER BY revenue DESC)              AS revenue_rank,
       ROUND(100.0 * revenue / SUM(revenue) OVER (), 2) AS pct_of_total
FROM client_revenue
ORDER BY revenue_rank;

-- 6b: top-10 clients' share of total revenue
WITH client_revenue AS (
    SELECT client_id, SUM(bill_amount) AS revenue
    FROM bills
    GROUP BY client_id
),
ranked AS (
    SELECT client_id, revenue,
           ROW_NUMBER() OVER (ORDER BY revenue DESC) AS rn
    FROM client_revenue
)
SELECT SUM(revenue) FILTER (WHERE rn <= 10)                                  AS top10_revenue,
       SUM(revenue)                                                          AS total_revenue,
       ROUND(100.0 * SUM(revenue) FILTER (WHERE rn <= 10) / SUM(revenue), 1) AS top10_share_pct
FROM ranked;

-- 6c: cumulative revenue share per client (Pareto curve data)
WITH client_revenue AS (
    SELECT client_id, SUM(bill_amount) AS revenue
    FROM bills
    GROUP BY client_id
),
cum AS (
    SELECT client_id,
           ROW_NUMBER() OVER (ORDER BY revenue DESC) AS rn,
           100.0 * SUM(revenue) OVER (ORDER BY revenue DESC ROWS UNBOUNDED PRECEDING)
                 / SUM(revenue) OVER ()              AS cumulative_pct
    FROM client_revenue
)
SELECT client_id, rn, ROUND(cumulative_pct, 1) AS cumulative_pct
FROM cum
ORDER BY rn;

-- 6d: number of clients needed to reach 80% of revenue
-- (cumulative_pct is not rounded before the filter, so 79.96 does not pass as 80)
WITH client_revenue AS (
    SELECT client_id, SUM(bill_amount) AS revenue
    FROM bills
    GROUP BY client_id
),
cum AS (
    SELECT ROW_NUMBER() OVER (ORDER BY revenue DESC) AS rn,
           100.0 * SUM(revenue) OVER (ORDER BY revenue DESC ROWS UNBOUNDED PRECEDING)
                 / SUM(revenue) OVER ()              AS cumulative_pct
    FROM client_revenue
)
SELECT MIN(rn) AS clients_for_80pct
FROM cum
WHERE cumulative_pct >= 80;