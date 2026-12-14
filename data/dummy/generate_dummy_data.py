"""
SYNTHETIC DATA GENERATOR - every number here is invented.
Do NOT quote any result from this data on a resume or in an interview.
Use it to build and test the pipeline, then re-run the same code on real data.
"""
import numpy as np, pandas as pd, os, random
from datetime import date, timedelta

SEED = 42
rng = np.random.default_rng(SEED)
random.seed(SEED)
OUT = "/home/claude/dummy_data"
os.makedirs(OUT, exist_ok=True)

START, END = date(2025, 4, 1), date(2026, 10, 31)   # END doubles as "data cut-off"
N_CLIENTS = 70

# ---------------- clients ----------------
types = rng.choice(["School", "College", "Hostel"], N_CLIENTS, p=[0.86, 0.08, 0.06])
cities = rng.choice(["Karaikal", "Nagapattinam", "Mayiladuthurai", "Thanjavur", "Tiruvarur", "Puducherry"],
                    N_CLIENTS, p=[0.30, 0.22, 0.16, 0.12, 0.10, 0.10])
weight = rng.lognormal(0, 0.95, N_CLIENTS)
w_norm = weight / np.median(weight)
terms = rng.choice([30, 45, 60], N_CLIENTS, p=[0.35, 0.4, 0.25])
delay_mean = np.clip(rng.gamma(2.0, 9.0, N_CLIENTS), 0, 90)      # days paid beyond terms
join_date = [date(2023, 1, 1)] * N_CLIENTS

ids = [f"Client_{i:03d}" for i in range(1, N_CLIENTS + 1)]
dormant = set(rng.choice(N_CLIENTS, 8, replace=False))
rest = [i for i in range(N_CLIENTS) if i not in dormant]
newc = set(rng.choice(rest, 6, replace=False))
active_from, active_to = {}, {}
for i in range(N_CLIENTS):
    active_from[i], active_to[i] = START, END
    if i in dormant:
        active_to[i] = date(2025, 11, 1) + timedelta(days=int(rng.integers(0, 200)))
    if i in newc:
        active_from[i] = date(2025, 9, 1) + timedelta(days=int(rng.integers(0, 200)))

clients = pd.DataFrame({
    "client_id": ids, "client_type": types, "city": cities,
    "payment_terms_days": terms,
})

# ---------------- products ----------------
prod_spec = [
    ("Notebooks", "Notebook 40pg", 14, .14), ("Notebooks", "Notebook 80pg", 24, .14),
    ("Notebooks", "Notebook 160pg", 44, .15), ("Notebooks", "Record Book", 58, .17),
    ("Notebooks", "Drawing Book", 30, .16), ("Notebooks", "Graph Book", 36, .16),
    ("Stationery", "Pen (box of 10)", 55, .27), ("Stationery", "Pencil (box of 10)", 38, .26),
    ("Stationery", "Eraser/Sharpener set", 20, .30), ("Stationery", "Scale 30cm", 9, .28),
    ("Stationery", "Marker pen pack", 65, .24), ("Stationery", "Glue stick", 12, .27),
    ("Bags", "School bag small", 260, .20), ("Bags", "School bag large", 420, .22),
    ("Bags", "Lunch bag", 120, .24), ("Bags", "Pouch", 40, .25),
    ("Uniforms", "Shirt fabric (m)", 85, .30), ("Uniforms", "Trouser fabric (m)", 120, .31),
    ("Uniforms", "Tie", 35, .34), ("Uniforms", "Belt", 45, .33), ("Uniforms", "Socks pair", 30, .29),
    ("Art & Geometry", "Geometry box", 70, .27), ("Art & Geometry", "Colour pencil set", 60, .28),
    ("Art & Geometry", "Crayon set", 35, .29), ("Art & Geometry", "Water colour set", 90, .26),
    ("Lab & Craft", "Lab record sheets (ream)", 210, .17), ("Lab & Craft", "Chart paper (pack)", 75, .18),
    ("Lab & Craft", "Craft kit", 110, .20),
    ("Files & Paper", "File folder", 28, .12), ("Files & Paper", "A4 paper ream", 235, .10),
]
products = pd.DataFrame(prod_spec, columns=["category", "product_name", "unit_cost", "margin_pct"])
products.insert(0, "product_id", [f"P{i:03d}" for i in range(1, len(products) + 1)])
products["list_rate"] = (products.unit_cost * (1 + products.margin_pct)).round(2)

# ---------------- bills ----------------
month_w = {1: .5, 2: .8, 3: 1.0, 4: 1.2, 5: 1.8, 6: 2.3, 7: 1.5, 8: .8, 9: .5, 10: .5, 11: .4, 12: .4}
all_days = [START + timedelta(days=d) for d in range((END - START).days + 1)]
day_w = np.array([month_w[d.month] for d in all_days])

def next_working(d):
    d2 = d + timedelta(days=1) if d.weekday() == 6 else d
    return min(d2, END)

bill_rows = []
for i in range(N_CLIENTS):
    n_year = int(np.clip(round(6 * w_norm[i] ** 0.6), 3, 30))
    lo, hi = active_from[i], active_to[i]
    mask = np.array([(lo <= d <= hi) for d in all_days])
    if mask.sum() < 30:
        continue
    w = day_w * mask
    frac_months = ((hi - lo).days + 1) / 30.4
    n = max(2, int(round(n_year * frac_months / 12)))
    picks = rng.choice(len(all_days), n, replace=False, p=w / w.sum())
    for k in picks:
        bill_rows.append((next_working(all_days[k]), i))
bills = pd.DataFrame(bill_rows, columns=["bill_date", "ci"]).sort_values(["bill_date", "ci"]).reset_index(drop=True)

# bill numbers: restart each April, ~18% gaps (bills for walk-in/cash sales not in this data)
def fy(d):
    y = d.year if d.month >= 4 else d.year - 1
    return f"{y}-{str(y + 1)[2:]}"
bills["financial_year"] = bills.bill_date.map(fy)
nums, last = [], {}
for f in bills.financial_year:
    last[f] = last.get(f, 0) + 1 + (1 if rng.random() < 0.18 else 0)
    nums.append(last[f])
bills["bill_no"] = nums

item_rows, amounts = [], []
for idx, r in bills.iterrows():
    target = rng.lognormal(np.log(28000 * max(w_norm[r.ci], 0.3) ** 0.45), 0.45)
    target = float(np.clip(target, 2500, 90000))
    k = int(rng.integers(2, 7))
    chosen = products.sample(k, random_state=int(rng.integers(1_000_000)))
    shares = rng.dirichlet(np.ones(k))
    total = 0
    for (pi, p), s in zip(chosen.iterrows(), shares):
        qty = max(1, int(round(s * target / p.list_rate)))
        line = round(qty * p.list_rate)
        item_rows.append((idx, p.product_id, qty, p.list_rate, line))
        total += line
    amounts.append(total)
bills["bill_amount"] = amounts
bills["bill_id"] = [f"B{i:05d}" for i in range(1, len(bills) + 1)]
bills["client_id"] = [ids[c] for c in bills.ci]

bill_items = pd.DataFrame(item_rows, columns=["bi", "product_id", "quantity", "rate", "line_amount"])
bill_items["bill_id"] = bills.loc[bill_items.bi, "bill_id"].values
bill_items.insert(0, "line_id", [f"L{i:06d}" for i in range(1, len(bill_items) + 1)])
bill_items = bill_items[["line_id", "bill_id", "product_id", "quantity", "rate", "line_amount"]]

# ---------------- payments (lump sums, not tied to invoices) ----------------
pay_rows = []
for i in range(N_CLIENTS):
    b = bills[bills.ci == i].sort_values("bill_date")
    if b.empty:
        continue
    due = [(r.bill_date + timedelta(days=int(terms[i]) + max(0, int(rng.normal(delay_mean[i], 10))))) for r in b.itertuples()]
    last_ev, paid = None, 0
    for d in sorted(due):
        if d > END or (last_ev and (d - last_ev).days < 14):
            continue
        billed = sum(r.bill_amount for r in b.itertuples() if r.bill_date + timedelta(days=int(terms[i])) <= d)
        owed = billed - paid
        if owed <= 0:
            continue
        amt = owed * rng.choice([1.0, 1.0, 0.8, 0.6], p=[.5, .25, .15, .10])
        amt = int(max(1000, round(amt / 500) * 500))
        pay_rows.append((ids[i], d, amt, rng.choice(["Bank transfer", "UPI", "Cheque", "Cash"], p=[.4, .2, .3, .1])))
        paid += amt
        last_ev = d
payments = pd.DataFrame(pay_rows, columns=["client_id", "payment_date", "amount", "mode"]).sort_values("payment_date").reset_index(drop=True)
payments.insert(0, "payment_id", [f"PAY{i:04d}" for i in range(1, len(payments) + 1)])

bills_out = bills[["bill_id", "financial_year", "bill_no", "bill_date", "client_id", "bill_amount"]]
bills_out = bills_out.assign(bill_no=bills_out.bill_no.map(lambda x: f"{x:03d}"))

# ---------------- hand-typed style ledger with injected mess ----------------
def inr(n):
    s = str(int(n))
    if len(s) <= 3:
        return s
    head, tail = s[:-3], s[-3:]
    parts = []
    while len(head) > 2:
        parts.insert(0, head[-2:]); head = head[:-2]
    if head: parts.insert(0, head)
    return ",".join(parts + [tail])

fmt = lambda d: d.strftime("%d/%m/%Y")
raw, key = [], []
for cid in ids:
    cb = bills_out[bills_out.client_id == cid]
    cp = payments[payments.client_id == cid]
    ev = [(r.bill_date, 0, r) for r in cb.itertuples()] + [(r.payment_date, 1, r) for r in cp.itertuples()]
    ev.sort(key=lambda e: (e[0], e[1]))
    for sno, (d, kind, r) in enumerate(ev, 1):
        name = f"Sample School {int(cid[-3:]):03d}"
        if kind == 0:
            raw.append([name, sno, fmt(d), r.bill_no, f"Rs. {inr(r.bill_amount)}", "", "", "", r.bill_id])
        else:
            raw.append([name, sno, "", "", "", fmt(d), f"Rs. {inr(r.amount)}", "", r.payment_id])
raw = pd.DataFrame(raw, columns=["Client", "S.No", "Bill Date", "Bill No.", "Bill Amount",
                                 "Advance Date", "Advance Amount", "Status", "_truth_id"])

def log(row, issue):
    key.append((int(row), issue))
bill_idx = raw.index[raw["Bill No."] != ""].tolist()
pay_idx = raw.index[raw["Advance Amount"] != ""].tolist()
pick = lambda pool, n: [int(x) for x in rng.choice(pool, n, replace=False)]

for r in pick(bill_idx, 25):
    raw.loc[r, "Bill Amount"] = raw.loc[r, "Bill Amount"].replace("Rs. ", "Rs.")
    log(r, "amount_prefix_spacing")
for r in pick(bill_idx, 10):
    d = pd.to_datetime(raw.loc[r, "Bill Date"], format="%d/%m/%Y")
    raw.loc[r, "Bill Date"] = d.strftime("%d-%m-%y"); log(r, "date_format_dd-mm-yy")
for r in pick(range(len(raw)), 15):
    raw.loc[r, "Client"] = rng.choice([raw.loc[r, "Client"].upper(), raw.loc[r, "Client"] + " ",
                                       raw.loc[r, "Client"].replace(" 0", " ")])
    log(r, "client_name_variant")
for r in pick(bill_idx, 6):
    raw.loc[r, "Bill No."] = ""; log(r, "missing_bill_no")
for r in pick(bill_idx, 5):
    amt = raw.loc[r, "Bill Amount"]; digits = "".join(c for c in amt if c.isdigit())
    if len(digits) >= 4:
        swapped = digits[:-2] + digits[-1] + digits[-2]
        if swapped != digits:
            raw.loc[r, "Bill Amount"] = "Rs. " + inr(int(swapped)); log(r, "transposed_digits_vs_clean_bills_csv")
for r in pick(pay_idx, 4):
    d = pd.to_datetime(raw.loc[r, "Advance Date"], format="%d/%m/%Y")
    raw.loc[r, "Advance Date"] = d.strftime("%d.%m.%Y"); log(r, "date_format_dd.mm.yyyy")
dups = raw.loc[pick(bill_idx, 12)].copy()
for r in dups.index: log(r, "duplicate_row_appended_at_end")
raw_final = pd.concat([raw, dups], ignore_index=True)
raw_final.insert(0, "row_id", range(1, len(raw_final) + 1))
key_df = pd.DataFrame(key, columns=["row_index_zero_based_in_pre_duplicate_data", "issue"]).sort_values("issue")

# ---------------- write ----------------
clients.to_csv(f"{OUT}/clients.csv", index=False)
products.to_csv(f"{OUT}/products.csv", index=False)
bills_out.to_csv(f"{OUT}/bills.csv", index=False)
bill_items.to_csv(f"{OUT}/bill_items.csv", index=False)
payments.to_csv(f"{OUT}/payments.csv", index=False)
raw_final.drop(columns=["_truth_id"]).to_csv(f"{OUT}/raw_ledger_typed.csv", index=False)
key_df.to_csv(f"{OUT}/issues_answer_key.csv", index=False)

# ---------------- sanity report ----------------
rev = bills.groupby("client_id").bill_amount.sum().sort_values(ascending=False)
mon = bills.groupby(bills.bill_date.map(lambda d: d.month)).bill_amount.sum()
print("clients with bills:", rev.size, "| bills:", len(bills), "| line items:", len(bill_items), "| payments:", len(payments))
print("total billed: Rs", f"{bills.bill_amount.sum():,}", "| total paid: Rs", f"{payments.amount.sum():,}")
print("top-10 client share: %.1f%%" % (100 * rev.head(10).sum() / rev.sum()))
print("monthly share of billing:\n", (100 * mon / mon.sum()).round(1).to_dict())
out = (bills.groupby("client_id").bill_amount.sum() - payments.groupby("client_id").amount.sum().reindex(rev.index).fillna(0))
print("clients with outstanding > 0:", int((out > 0).sum()), "| total outstanding: Rs", f"{int(out.sum()):,}", "| overpaid clients:", int((out < 0).sum()))
print("bill amount range:", bills.bill_amount.min(), bills.bill_amount.max(), "| median", int(bills.bill_amount.median()))
print("issues injected:\n", key_df.issue.value_counts().to_string())
