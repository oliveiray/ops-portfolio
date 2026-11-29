-- ============================================================================
-- STEP 1: CTE (Common Table Expression) to select ~62% of customers who actually convert
-- ============================================================================
-- Conversion probability is tied to plan_tier so Power BI slicers show realistic business patterns
WITH converting_customers AS (
  SELECT id, created_at, plan_tier, country
  FROM public.customers
  WHERE 
    (plan_tier = 'Enterprise' AND random() < 0.95) -- 95% of Enterprise accounts buy
    OR (plan_tier = 'Pro' AND random() < 0.85)  -- 85% of Pro accounts buy
    OR (plan_tier = 'Free' AND random() < 0.45) -- 45% of Free accounts buy add-ons/upgrades
)
INSERT INTO public.sales (
  customer_id,
  created_at,
  product_name,
  billing_cycle,
  amount_usd,
  payment_method,
  payment_status,
  failure_reason
)
SELECT 
  c.id AS customer_id,
  -- Guarantees every sale occurs AFTER the customer signed up and BEFORE right now
  c.created_at + (random() * (NOW() - c.created_at)) AS created_at,
  tx.product_name,
  tx.billing_cycle,
  tx.amount_usd,
  tx.payment_method,
  st.payment_status,
  CASE 
    WHEN st.payment_status = 'Rejected' THEN 
      (ARRAY['Insufficient Funds', 'Card Declined by Issuer', 'Suspected Fraud', 'Expired Card'])[floor(random() * 4 + 1)::int]
    ELSE NULL 
  END AS failure_reason
FROM converting_customers AS c

-- ============================================================================
-- STEP 2: Generate multiple orders per customer (Enterprise buys more frequently than Free)
-- ============================================================================
CROSS JOIN LATERAL generate_series(
  1,
  CASE
    WHEN c.plan_tier = 'Enterprise' THEN floor(random() * 5 + 2)::int -- 2 to 6 orders
    WHEN c.plan_tier = 'Pro'        THEN floor(random() * 4 + 1)::int -- 1 to 4 orders 
    ELSE floor(random() * 2 + 1)::int                                 -- 1 to 2 orders
  END
) AS order_num

-- ============================================================================
-- STEP 3: Assign product, price, and regional payment method based on tier & country
-- ============================================================================
CROSS JOIN LATERAL (
  SELECT 
    CASE 
      WHEN c.plan_tier = 'Enterprise' THEN (ARRAY['Enterprise License', 'Dedicated Support Add-on'])[floor(random() * 2 + 1)::int]
      WHEN c.plan_tier = 'Pro'        THEN (ARRAY['Pro Monthly', 'Pro Annual', 'API Credits Pack'])[floor(random() * 3 + 1)::int]
      ELSE (ARRAY['Starter Pack', 'API Credits Pack'])[floor(random() * 2 + 1)::int]
    END AS product_name,
    CASE 
      WHEN c.plan_tier = 'Enterprise' THEN (ARRAY['Annual', 'Monthly'])[floor(random() * 2 + 1)::int]
      WHEN c.plan_tier = 'Pro'        THEN (ARRAY['Monthly', 'Annual', 'One-Time'])[floor(random() * 3 + 1)::int]
      ELSE 'One-Time'
    END AS billing_cycle,
    CASE 
      WHEN c.plan_tier = 'Enterprise' THEN (ARRAY[499.00, 999.00, 2400.00])[floor(random() * 3 + 1)::int]
      WHEN c.plan_tier = 'Pro'        THEN (ARRAY[49.00, 99.00, 490.00])[floor(random() * 3 + 1)::int]
      ELSE (ARRAY[19.00, 29.00, 59.00])[floor(random() * 3 + 1)::int]
    END AS amount_usd,
    CASE
      WHEN c.country = 'USA'     THEN (ARRAY['Credit Card', 'Credit Card', 'PayPal', 'ACH'])[floor(random() * 4 + 1)::int]
      WHEN c.country = 'Brazil'  THEN (ARRAY['Credit Card', 'Credit Card', 'Pix', 'Pix', 'PayPal'])[floor(random() * 5 + 1)::int]
      WHEN c.country = 'Germany' THEN (ARRAY['Credit Card', 'SEPA', 'SEPA', 'PayPal'])[floor(random() * 4 + 1)::int]
      ELSE (ARRAY['Credit Card', 'Credit Card', 'PayPal'])[floor(random() * 3 + 1)::int]
    END AS payment_method
  WHERE c.id > 0 AND order_num > 0 -- Forces PostGres to re-roll random() for every single order
) AS tx

-- ============================================================================
-- STEP 4: Correlate rejection rates with country & payment method (Real-world Ops insight)
-- ============================================================================
CROSS JOIN LATERAL (
  SELECT 
    CASE 
      -- Higher card rejection rate in Brazil (20% rejected, 5% refunded, 75% approved)
      WHEN c.country = 'Brazil' AND tx.payment_method = 'Credit Card' THEN 
        CASE WHEN random() < 0.20 THEN 'Rejected' WHEN random() < 0.05 THEN 'Refunded' ELSE 'Approved' END 
        -- Standard card rejection rate elsewhere (10% rejected, 5% refunded, 85% approved)
      WHEN tx.payment_method = 'Credit Card' THEN 
        CASE WHEN random() < 0.10 THEN 'Rejected' WHEN random() < 0.05 THEN 'Refunded' ELSE 'Approved' END 
        -- Local bank transfers (Pix, ACH, SEPA) & PayPal rarely fail (3% rejected, 4% refunded)
      ELSE 
        CASE WHEN random() < 0.03 THEN 'Rejected' WHEN random() < 0.04 THEN 'Refunded' ELSE 'Approved' END 
    END AS payment_status
  WHERE c.id > 0 AND order_num > 0
) AS st;