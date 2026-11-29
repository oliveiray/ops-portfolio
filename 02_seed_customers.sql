INSERT INTO public.customers (
  created_at,
  first_name,
  last_name,
  email,
  plan_tier,
  acquisition_channel,
  country,
  state,
  city
)
SELECT
  NOW() - (random() * INTERVAL '365 days') AS created_at,
  (ARRAY['Alex', 'Jordan', 'Taylor', 'Morgan', 'Casey', 'Sam', 'Lucas', 'Sofia', 'Mateo', 'Jennifer', 'Christopher', 'Emma'])[floor(random() * 12 + 1)::int] AS first_name,
  (ARRAY['Silva','Smith', 'Johnson', 'Brown', 'Garcia', 'Miller', 'Davis','Fox', 'Oliveira', 'Lima', 'Wilson', 'Schmidt'])[floor(random() * 12 + 1)::int] AS last_name,
  'customer_' || gs || '@example.com' AS email,
  (ARRAY['Free', 'Free', 'Free', 'Free', 'Free', 'Free', 'Pro', 'Pro', 'Pro', 'Enterprise'])[floor(random() * 10 + 1)::int] AS plan_tier,
  (ARRAY['Organic', 'Organic', 'Paid Ads', 'Paid Ads', 'Referral', 'Partner'])[floor(random() * 6 + 1)::int] AS acquisition_channel,
  base.country,
  loc.state,
  loc.city
FROM generate_series(1, 1000) AS gs
CROSS JOIN LATERAL(
  SELECT
    -- 5 out of 10 = exact 50% USA
    (ARRAY['USA', 'USA', 'USA', 'USA', 'USA', 'Brazil', 'Brazil', 'UK', 'Canada', 'Germany'])[floor(random() * 10 + 1)::int] AS country,
    floor(random() * 6 + 1)::int AS us_idx
    WHERE gs > 0
) AS base
CROSS JOIN LATERAL(
  SELECT
    CASE
      WHEN base.country = 'USA' THEN (ARRAY['CA', 'NY', 'FL', 'TX', 'WA', 'IL'])[base.us_idx]
      ELSE NULL
    END AS state,
    CASE
      WHEN base.country = 'USA' AND base.us_idx = 1 THEN (ARRAY['Los Angeles', 'San Francisco', 'San Diego'])[floor(random() * 3 + 1)::int]
      WHEN base.country = 'USA' AND base.us_idx = 2 THEN (ARRAY['New York', 'Bronx', 'Buffalo'])[floor(random() * 3 + 1)::int]
      WHEN base.country = 'USA' AND base.us_idx = 3 THEN (ARRAY['Miami', 'West Palm Beach', 'Orlando'])[floor(random() * 3 + 1)::int]
      WHEN base.country = 'USA' AND base.us_idx = 4 THEN (ARRAY['Houston', 'Dallas', 'El Paso'])[floor(random() * 3 + 1)::int]
      WHEN base.country = 'USA' AND base.us_idx = 5 THEN (ARRAY['Seattle', 'Spokane', 'Tacoma'])[floor(random() * 3 + 1)::int]
      WHEN base.country = 'USA' AND base.us_idx = 6 THEN (ARRAY['Chicago', 'Naperville', 'Joliet'])[floor(random() * 3 + 1)::int]
      WHEN base.country = 'Brazil' THEN (ARRAY['São Paulo', 'Rio de Janeiro', 'Curitiba'])[floor(random() * 3 + 1)::int]
      WHEN base.country = 'UK' THEN (ARRAY['London', 'Manchester', 'Edinburgh'])[floor(random() * 3 + 1)::int]
      WHEN base.country = 'Canada' THEN (ARRAY['Toronto', 'Vancouver', 'Montreal'])[floor(random() * 3 + 1)::int]
      ELSE (ARRAY['Berlin', 'Munich', 'Hamburg'])[floor(random() * 3 + 1)::int]
    END AS city
  WHERE gs > 0
) AS loc;