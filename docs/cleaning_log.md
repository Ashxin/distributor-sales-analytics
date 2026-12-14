## Decisions
- Client names: extract the number and rebuild as Client_001 style IDs
- Dates: convert all three formats to real dates (dd/mm/yyyy, dd-mm-yy, dd.mm.yyyy)
- Amounts: strip "Rs.", spaces and commas, store as whole rupees
- Duplicates: removed 12 exact repeats (same client, date, bill no, amounts), kept the first copy
- Missing bill numbers: 6 bills kept and flagged (bill_no_missing = True); numbers not invented, because the amount still counts as revenue
- Status column: dropped, because it was empty in all rows; paid/unpaid will be derived later
- Financial year: derived from bill date (April to March) because bill numbers restart every April
- Split into bills and payments tables, because payments are lump sums not tied to a bill

## Validation (dummy data only)
- Cross-checked cleaned bills against the answer file: found N amounts with swapped digits
- Corrections listed in docs/manual_corrections.csv
- Real-data equivalent: monthly control totals from the billing book plus a random 5% check against paper