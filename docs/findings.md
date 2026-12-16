# Findings (synthetic practice data; replace with real numbers later)

## 1. Revenue concentration

**What I found**
- The top 10 clients (14% of 70) generate 50.7% of revenue (Rs 1.65 crore of Rs 3.24 crore).
- It takes 31 clients (44% of the base) to reach 80% of revenue.
- The single largest client accounts for 11.7% of revenue, and the top 3 together for 25.1%.

**What it means**
Revenue is moderately concentrated, less than the classic 80/20 rule. The top 10 matter a lot, but the middle tier (clients ranked 11 to 31) contributes about 29% of revenue, so it can't be ignored. The real risk is dependence on a few accounts: losing the largest client alone would remove roughly one-ninth of revenue.

**Recommendation**
1. Give the top 10 clients priority treatment: a named contact, stock reserved before the school-reopening peak, and a call whenever one of them goes quiet.
2. Track the top 10's order gaps against their usual cycle (analysis 5), so a slipping client is caught early.
3. Grow clients ranked 11 to 31, since moving a few of them up changes the total more than chasing new small schools.


## Seasonality (synthetic data, not a real result)

**Question:** How strong is the school-reopening peak, and is revenue growing or shrinking year on year?

**Method:** Monthly revenue from `bills` using `DATE_TRUNC`, month-over-month change with `LAG`, and share of year with `SUM() OVER ()`. The seasonal shape is measured on the one complete financial year (FY 2025-26, Apr 2025 to Mar 2026). The data runs Apr 2025 to Oct 2026, so April to October appears twice, and averaging all 19 months would count those months double. The year-on-year comparison uses Apr to Oct only, in both years.

**Findings:**
- The peak is strong. The best month is 2.39 times the average month.
- May to July bring 48.6% of the year's revenue.
- Like-for-like, Apr to Oct 2026 revenue (12,611,453) is 15.1% below Apr to Oct 2025 (14,862,316).

**Recommendation:**
1. Plan stock, cash and staffing for the reopening peak. Have inventory ordered and working capital arranged before April, since May to July carry about half of the year.
2. Investigate the 15.1% like-for-like fall before drawing conclusions. The data shows that revenue fell, not why. First checks: how much of the drop comes from the 8 dormant clients, and how much the 6 new clients offset it. Step 9 (reorder cycles) will help answer this.

**Limitation:** Only one complete financial year exists, so the shape of the seasonal pattern rests on a single year.