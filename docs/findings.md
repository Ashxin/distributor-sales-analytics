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

## Receivables aging (synthetic data, not a real result)

**Question:** Which clients pay late, and what does the aging profile look like?

**Method:** Payments in the ledger are lump sums not tied to bills, so they are allocated to bills with a **FIFO assumption**: each client's total payments settle the oldest bills first. In SQL, the running total of billed amounts per client (`SUM() OVER (PARTITION BY client_id ORDER BY bill_date, bill_id)`) is compared with the client's total paid, giving the unpaid amount per bill. Due date is bill date plus the client's payment terms, and aging is measured as of **31 Oct 2026**, the last date in the data.

**Findings (as of 31 Oct 2026):**
- 82 bills have an unpaid balance, totalling 1,780,833.
- 1,239,366 (69.6%) is not yet due. 541,467 (30.4%) across 48 bills is overdue.
- Overdue by bucket: 1-30 days 325,098 (18.3%), 31-60 days 126,621 (7.1%), 61-90 days 35,022 (2.0%), 90+ days 54,726 (3.1%).
- 89,748 (5.0%) is more than 60 days overdue.
- The 13 bills in the 90+ bucket average about 4,210 each, so the oldest balances are small.

**Recommendation:**
1. Start collection with the 1-30 day bucket. It holds the largest overdue amount (325,098), and a reminder call is most effective before the balance ages further.
2. Review the 13 bills in the 90+ bucket one by one and decide whether each gets a final follow-up or is written off. Their value is small, but they are the oldest balances.
3. Identify which clients account for the overdue amount, so calls go to the clients that matter most.

**Limitations:** FIFO is an assumption, because the ledger does not say which bill each payment settles. A different allocation would change the buckets, not the total unpaid. A few clients paid slightly more than they were billed; their overpayment is counted as zero unpaid, not as a credit. The ledger has no payment dates per bill, so days overdue is measured from the due date to the fixed as-of date.