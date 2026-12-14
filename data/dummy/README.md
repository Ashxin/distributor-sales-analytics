# Synthetic practice data: B2B school supplies distributor

**Every value here is invented.** Use it to build and test your pipeline (clean, model, SQL, dashboard).
Never quote findings from this data on a resume, in the README, or in an interview. Re-run the same code on the real ledger data and report only those results.

Period: 2025-04-01 to 2026-10-31 (financial years 2025-26 and part of 2026-27). Generated with seed 42 by `generate_dummy_data.py`.

| File | Rows | What it is |
|---|---|---|
| clients.csv | 70 | Anonymized IDs, client_type, city, payment_terms_days |
| products.csv | 30 | 7 categories, unit_cost, margin_pct, list_rate |
| bills.csv | 766 | Clean bill headers. Bill numbers restart each April and are zero-padded |
| bill_items.csv | 3,103 | Line items. Your real ledger has no line items, so treat this as practice for the margin question only |
| payments.csv | 496 | Lump-sum payments, not linked to bills (needs a FIFO allocation rule) |
| raw_ledger_typed.csv | 1,274 | Hand-typed ledger layout like your Balu Industries PDF, with injected mess. This is your cleaning exercise |
| issues_answer_key.csv | 77 | Which issues were injected. Peek only after you have written your own audit |

## Built-in patterns to discover (no answers given)
Revenue concentration, a school-reopening seasonal peak, slow and fast payers, some dormant clients, some new clients, and a few clients who paid slightly over what they were billed.

## Suggested use
1. Audit and clean `raw_ledger_typed.csv` in pandas, logging each decision in cleaning_log.md.
2. Compare your cleaned result to `bills.csv` and `payments.csv`. Differences mean a cleaning bug or an unfixed issue.
3. Load the clean tables into PostgreSQL and write the six SQL analyses.
