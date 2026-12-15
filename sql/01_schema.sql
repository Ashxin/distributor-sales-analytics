DROP TABLE IF EXISTS payments, bills, clients CASCADE;

CREATE TABLE clients (
    client_id TEXT PRIMARY KEY,
    client_type TEXT,
    city TEXT,
    payment_terms_days INT
);

CREATE TABLE bills (
    bill_id          SERIAL PRIMARY KEY,
    client_id        TEXT NOT NULL REFERENCES clients(client_id),
    financial_year   TEXT NOT NULL,
    bill_no          TEXT,
    bill_date        DATE NOT NULL,
    bill_amount      INT  NOT NULL CHECK (bill_amount > 0),
    bill_no_missing  BOOLEAN NOT NULL DEFAULT FALSE,
    UNIQUE (financial_year, bill_no)
);

CREATE TABLE payments (
    payment_id   SERIAL PRIMARY KEY,
    client_id    TEXT NOT NULL REFERENCES clients(client_id),
    pay_date     DATE NOT NULL,
    pay_amount   INT  NOT NULL CHECK (pay_amount > 0)
);