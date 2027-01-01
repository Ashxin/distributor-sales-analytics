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
- Overdue is concentrated: 40 clients have an overdue balance, but Client_039 alone holds 132,134 (24.4%), the top 3 clients hold 43.0%, and the top 10 clients hold 80.7%.
- Amount and lateness are different problems. Client_032 (53,850) and Client_048 (46,946) are only 2 and 5 days overdue. Client_022 owes 40,424 and its oldest bill is 307 days overdue.
- 19 clients owe less than 200 each (1,606 together, 0.3% of the overdue amount). These are likely small leftovers from allocating round-number payments to bills with uneven amounts, not real arrears.

**Recommendation:**
1. Call the top 10 clients by overdue amount first (Client_039, 032, 048, 022, 046, 011, 068, 030, 041, 051). They hold 80.7% of the overdue money.
2. Treat Client_022 separately: its oldest bill is 307 days overdue, so it needs a firm follow-up on the whole balance, not a reminder.
3. Ignore balances under about 500 in collection calls. They cost more to chase than they return, and they are probably rounding leftovers.
4. Start the 1-30 day bucket (325,098) now. A reminder works best before the balance ages further.

**Limitations:** FIFO is an assumption, because the ledger does not say which bill each payment settles. A different allocation would change the buckets and the client ranking, not the total unpaid. 18 clients paid slightly more than they were billed (5,066 in total, the largest 948). Their overpayment is counted as zero unpaid, not as a credit, so total unpaid (1,780,833) is 5,066 higher than billed minus paid (1,775,767). Days overdue is measured from the due date to the fixed as-of date.

## Reorder behaviour (synthetic data, not a real result)

**Question:** Which clients are overdue for a reorder, against their own usual ordering pattern?

**Method:** For each client, the gap in days between consecutive bills is computed with `LAG`, then averaged to get that client's typical reorder cycle. A client is flagged overdue if the time since their last bill (as of **31 Oct 2026**) exceeds **2x their own average gap**, and only if they have at least **5** historical gaps (6 or more bills). The floor was added after testing the 2x rule on its own: it flagged 22 clients, but several of the extra ones had only 3 or 4 historical orders, so a single unusually long wait inflated their average and their ratio. Requiring at least 5 gaps removed 7 of those noisy cases and left a tighter, more defensible list.

**Findings (as of 31 Oct 2026):**
- 15 of 70 clients (21%) are overdue for reorder by this rule.
- The most extreme cases: Client_043 (usual gap 18.3 days, now 416 days since last order, 22.7x), Client_059 (29.9 days usual, 339 days since, 11.3x), and Client_053 (21.9 days usual, 222 days since, 10.1x).
- Several flagged clients have a solid order history behind the average, so the signal is trustworthy: Client_052 (17 gaps, 8.6x), Client_064 (21 gaps, 5.0x), Client_025 (32 gaps, 4.8x).
- A client can have one very large historical gap and still not be currently overdue. Client_022's biggest single gap was 303 days, but its most recent bill was only 49 days before the as-of date (0.4x its average), so it is not flagged.

**Recommendation:**
1. Start outreach with Client_043, 059 and 053. Their ratios are far beyond the rest, and all have enough order history (7 or more gaps) to trust the average.
2. Treat the 15 flagged clients as a watchlist for Step 10's segmentation, alongside the receivables and concentration results, rather than acting on reorder lapse alone.
3. For clients with fewer than 5 historical orders, the average gap is unreliable; don't apply this rule to them, and judge them case by case instead.

**Limitations:** The threshold (2x the client's own average, with a 5-gap minimum) is a judgment call tuned against this dataset, not a fixed industry rule. A client who orders rarely but regularly (long average gap, few orders) is harder to assess with this method. The rule only looks at the gap since the last bill; it does not distinguish a client who stopped entirely from one who is simply mid-cycle.


## Segmentation (RFM) (synthetic data, not a real result)

**Question:** Group clients by value and behaviour so the owner can act differently on each group.

**Method:** Each client is scored 1 (worst) to 5 (best) on three measures using `NTILE(5)`: Recency (days since last bill, inverted so recent = 5), Frequency (bill count), and Monetary (total revenue). The three scores are combined with simple rules into five segments: Champions (all three high), At Risk (recency low, but frequency or revenue high), New / Occasional (recent but infrequent), Dormant (all three low), and Steady (everyone else).

**Findings:**
- Champions: 16 clients (24%). Strong across recency, frequency and revenue; includes several of the top-10 revenue clients from the concentration analysis (Client_018, 020, 027, 029, 039).
- At Risk: 10 clients (13%). Previously high-value (frequency or revenue score 4+) but now quiet on recency. Client_052 and Client_053 are the sharpest cases: both scored 5 on frequency and revenue but 1 on recency, and both are fully paid up, so the drop-off is not a payment dispute.
- Dormant: 14 clients (20%). Low on all three measures; this group overlaps heavily with the 15 clients flagged "overdue for reorder" in Step 9.
- New / Occasional: 4 clients (6%). Recent orders but low frequency; RFM alone cannot tell a brand-new client from an occasional one.
- Steady: 26 clients (37%), the largest group, with no outstanding signal on any measure.

**Recommendation:**
1. Protect the 17 Champions: assign a named contact and prioritise their service, since they carry a large share of revenue (several also lead the concentration ranking from Step 6).
2. Call the 9 At Risk clients first, starting with Client_052 and Client_053. They were worth the most and have gone quiet without an unpaid balance to explain it, so a direct check-in is the highest-value use of outreach time.
3. Don't spend collection or sales effort on the 14 Dormant clients without a specific reason; treat them as a separate win-back campaign rather than routine follow-up.
4. Watch the 4 New / Occasional clients over the next quarter to see whether they become Steady or fade, since the data alone can't tell which this is.

**Limitations:** `NTILE(5)` splits clients into equal-sized groups regardless of natural breaks in the data, so a client just above or below a cutoff can land in a different bucket than a very similar client. The segment rules are a judgment call, not a standard industry formula. Recency, frequency and monetary are each scored independently, so a client can score well on one and poorly on another without that nuance showing in the final label.