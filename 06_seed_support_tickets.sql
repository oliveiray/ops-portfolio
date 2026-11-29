-- ============================================================================
-- Clear any previous test data
-- ============================================================================
TRUNCATE TABLE public.support_tickets RESTART IDENTITY;

-- ============================================================================
-- PART 1: BILLING TICKETS TRIGGERED BY REJECTED PAYMENTS
-- ============================================================================
WITH rejected_sales AS (
  SELECT 
    s.customer_id,
    s.created_at AS sale_date,
    s.payment_method,
    c.plan_tier,
    c.country
  FROM public.sales AS s 
  JOIN public.customers AS c ON s.customer_id = c.id 
  WHERE s.payment_status = 'Rejected'
    AND random() < 0.70 --70% of rejected payments trigger a support ticket
)
INSERT INTO public.support_tickets(
  customer_id, created_at, resolved_at, channel, status,
  raw_message, cleaned_summary, category, urgency, sentiment
)
SELECT 
  r.customer_id,
  t.ticket_created_at,
  CASE 
    WHEN t.ticket_status IN ('Resolved', 'Closed') THEN 
      GREATEST(
        t.ticket_created_at,
        LEAST(t.ticket_created_at + (t.resolution_hours || ' hours')::interval, NOW())
      )
    ELSE NULL 
  END AS resolved_at,
  t.channel,
  t.ticket_status,
  'My ' || r.payment_method || ' payment was rejected and I cannot access my account. Please fix this ASAP' AS raw_message,
  'Payment failure via ' || r.payment_method || ' blocking account access.' AS clean_summary,
  'Billing' AS category,
  CASE WHEN r.plan_tier = 'Enterprise' OR random() < 0.35 THEN 'Critical' ELSE 'High' END AS urgency,
  'Negative' AS sentiment
  FROM rejected_sales AS r 
  CROSS JOIN LATERAL (
    SELECT 
      LEAST(r.sale_date + (floor(random() * 24 + 1) || ' hours')::interval, NOW()) AS ticket_created_at,
      (ARRAY['Chat', 'Email', 'WhatsApp', 'Phone', 'Web Form'])[floor(random() * 5 + 1)::int] AS channel,
      CASE 
        WHEN random() <0.55 THEN 'Closed'
        WHEN random() <0.85 THEN 'Resolved'
        WHEN random() <0.93 THEN 'In Progress'
        ELSE 'Open'
      END AS ticket_status,
      CASE 
        WHEN r.plan_tier = 'Enterprise' THEN floor(random() * 8 + 1)::int
        WHEN r.plan_tier = 'Pro'        THEN floor(random() * 20 + 1)::int 
        ELSE floor(random() * 60 + 12)::int 
      END AS resolution_hours
  ) AS t;

-- ============================================================================
-- PART 2: GENERAL SUPPORT TICKETS (TECHNICAL, ACCOUNT, FEATURE REQUEST)
-- ============================================================================
WITH general_requesters AS (
  SELECT id AS customer_id, created_at AS signup_date, plan_tier 
  FROM public.customers 
  WHERE random() < 0.30 -- 30% of all customers open general tickets
)
INSERT INTO public.support_tickets (
  customer_id, created_at, resolved_at, channel, status, 
  raw_message, cleaned_summary, category, urgency, sentiment
)
SELECT 
  g.customer_id,
  t.ticket_created_at,
  CASE 
    WHEN t.ticket_status IN ('Resolved', 'Closed') THEN 
      GREATEST(
        t.ticket_created_at,
        LEAST(t.ticket_created_at + (t.resolution_hours || ' hours')::interval, NOW())
      )
    ELSE NULL 
  END AS resolved_at,
  t.channel,
  t.ticket_status,
  CASE t.category
    WHEN 'Technical'       THEN 'The dashboard is timing out when I export monthly reports.'
    WHEN 'Account'         THEN 'Need help updating team permissions and adding a new admin user.'
    ELSE                        'Would love to see a native Slack alert integration in the next release.'
  END AS raw_message,
  CASE t.category
    WHEN 'Technical'       THEN 'Report export timeout issue on dashboard.'
    WHEN 'Account'         THEN 'Request to update team roles and admin access.'
    ELSE                        'Customer requested native Slack alert integration.'
  END AS cleaned_summary,
  t.category,
  CASE 
    WHEN t.category = 'Feature Request' THEN 'Low'
    WHEN g.plan_tier = 'Enterprise'     THEN 'High'
    WHEN random() < 0.60                THEN 'Medium'
    ELSE 'Low'
  END AS urgency,
  CASE
    WHEN t.category = 'Feature Request' THEN 'Positive'
    WHEN t.category = 'Technical'       THEN 'Negative'
    ELSE 'Neutral'
  END AS sentiment
FROM general_requesters AS g 
CROSS JOIN LATERAL generate_series(1, floor(random() * 2 + 1)::int) AS ticket_num
CROSS JOIN LATERAL (
  SELECT 
    LEAST(g.signup_date + (floor(random() * 120 + 1) || ' days')::interval, NOW()) AS ticket_created_at,
    (ARRAY['Email', 'Chat', 'Web Form', 'WhatsApp', 'Phone'])[floor(random() * 5 + 1)::int] AS channel,
    (ARRAY['Technical', 'Account', 'Feature Request'])[floor(random() * 3 + 1)::int] AS category,
    CASE 
      WHEN random() < 0.50 THEN 'Closed'
      WHEN random() < 0.85 THEN 'Resolved'
      WHEN random() < 0.93 THEN 'In Progress'
      ELSE 'Open'
    END AS ticket_status,
    CASE 
      WHEN g.plan_tier = 'Enterprise' THEN floor(random() * 8 + 1)::int 
      WHEN g.plan_tier = 'Pro'        THEN floor(random() * 20 + 1)::int
      ELSE floor(random() * 60 + 12)::int
    END AS resolution_hours
) AS t;