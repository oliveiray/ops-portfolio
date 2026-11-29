CREATE TABLE public.customers(
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  first_name TEXT NOT NULL,
  last_name TEXT NOT NULL,
  full_name TEXT GENERATED ALWAYS AS (first_name || ' ' || last_name) STORED,
  email TEXT NOT NULL UNIQUE,
  plan_tier TEXT NOT NULL DEFAULT 'Free' CHECK (plan_tier IN ('Free', 'Pro', 'Enterprise')),
  acquisition_channel TEXT NOT NULL,    -- 'Organic', 'Paid Ads', 'Referral', 'Partner'
  country TEXT NOT NULL,
  state TEXT,
  city TEXT NOT NULL,
  CONSTRAINT chk_us_state CHECK (
    (country = 'USA' AND state IS NOT NULL)
    OR
    (country <> 'USA' AND state IS NULL)
  )
);