CREATE TABLE public.sales (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

  -- FOREIGN KEY: Links every sale to an existing customer in public.customers
  -- ON DELETE CASCADE: If a customer is deleted, their sales are automatically cleaned up
  customer_id BIGINT NOT NULL REFERENCES public.customers(id) ON DELETE CASCADE,

  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  product_name TEXT NOT NULL,
  billing_cycle TEXT NOT NULL CHECK (billing_cycle IN ('Monthly', 'Annual', 'One-Time')),

  -- NUMERIC(10, 2): Exact precision for money (up to 99,999,999.99) — never use FLOAT for currency
  amount_usd NUMERIC(10,2) NOT NULL CHECK (amount_usd > 0),

  payment_method TEXT NOT NULL CHECK (payment_method IN ('Credit Card', 'PayPal', 'ACH', 'Pix', 'SEPA')),
  payment_status TEXT NOT NULL CHECK (payment_status IN ('Approved', 'Rejected', 'Refunded')),
  failure_reason TEXT,

-- TABLE-LEVEL CONSTRAINT: Forces failure_reason to exist ONLY when payment_status = 'Rejected'
CONSTRAINT chk_failure_reason CHECK(
    (payment_status = 'Rejected' AND failure_reason IS NOT NULL)
    OR
    (payment_status <> 'Rejected' AND failure_reason IS NULL)
  ) 
);

-- INDEXES: Speed up Power BI joins and monthly time-series filtering
CREATE INDEX idx_sales_customer_id ON public.sales(customer_id);
CREATE INDEX idx_sales_created_at ON public.sales (created_at);