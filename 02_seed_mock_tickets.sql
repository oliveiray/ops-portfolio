INSERT INTO public.support_tickets (
  created_at,
  customer_name,
  customer_email,
  channel,
  raw_message,
  cleaned_summary,
  category,
  urgency,
  sentiment,
  status,
  sla_target_hours,
  resolution_hours,
  sla_met,
  is_test
)
SELECT 
  --Random timestamps over the last 90 days
  NOW() - (random() * INTERVAL '90 days') AS created_at,
  'Customer ' || gs AS customer_name,
  'customer' || gs || '@example.com' AS customer_email,
  (ARRAY['Email', 'Chat', 'Phone', 'Web Form', 'Web Form'])[floor(random() * 5 + 1)] AS channel,
  raw_msg,
  clean_msg,
  cat,
  urg,
  CASE 
    WHEN urg IN ('Critical', 'High') THEN (ARRAY['Negative', 'Negative', 'Neutral'])[floor(random() * 3 + 1)]
    ELSE (ARRAY['Neutral', 'Positive', 'Negative'])[floor(random() * 3 + 1)]
  END AS sentiment,
  CASE 
    WHEN gs > 475 THEN 'Open'
    WHEN gs > 460 THEN 'In Progress'
    WHEN urg = 'Critical' AND random() 0.3 THEN 'Escalated'
    ELSE 'Resolved'
  END AS status,
  sla_hrs,
  res_hrs,
  (res_hrs <= sla_hrs) AS sla_met,
  FALSE AS is_test
FROM generate_series(1,500) AS gs
CROSS JOIN LATERAL (
  SELECT
    (ARRAY['Billing', 'Technical', 'Account Access', 'Refund'])[floor(random() * 4 + 1)] AS cat,
    (ARRAY['Low', 'Medium', 'Medium', 'High', 'Critical'])[floor(random() *5 + 1)] AS urg
    floor(random() *2 + 1) AS variant   -- Generates 1 or 2 for every row
) AS base
CROSS JOIN LATERAL(
  SELECT
    CASE
      WHEN 'Billing' THEN 'hey i got charged twice on my card pls fix asap!!'
      WHEN 'Technical' AND base.variant = 1 THEN 'app keeps crashing whenever i try to export pdf report'
      WHEN 'Technical' AND base.variant = 2 THEN 'app takes too long to respond when filtering products'
      WHEN 'Account Access' THEN 'locked out of my account resent link not work'
      ELSE 'want to cancel my subscription and get a refund for this month'
    END AS raw_msg,
    CASE 
      WHEN base.cat = 'Billing' THEN 'Duplicate charge reported on customer credit card.'
      WHEN base.cat = 'Technical' AND base.variant = 1 THEN 'Application crash during PDF report export.'
      WHEN base.cat = 'Technical' AND base.variant = 1 THEN 'High latency reported when filtering product catalog.'
      WHEN base.cat =  'Account Access' THEN 'User locked out; password reset link failing.'
      ELSE 'Subscription cancellation and monthly refund request.'
    END AS clean_msg,
    CASE base.urg
      WHEN 'Critical' THEN 2
      WHEN 'High' THEN 4
      WHEN 'Medium' THEN 12
      ELSE 24
    END AS sla_hrs,
    ROUND((
      CASE base.urg
        WHEN 'Critical' THEN 0.5 + random() * 3.0
        WHEN 'High' THEN 1.0 + random() * 5.0
        WHEN 'Medium' THEN 2.0 + random() * 14.0
        ELSE 4.0 + random() * 26.0
      END
    )::numeric, 2) AS res_hrs
) AS details;