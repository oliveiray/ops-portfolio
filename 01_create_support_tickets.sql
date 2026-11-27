CREATE TABLE public.support_tickets (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  customer_name TEXT NOT NULL,
  customer_email TEXT NOT NULL,
  channel TEXT NOT NULL,        -- 'Email', 'Chat', 'Phone', 'Web Form'
  raw_message TEXT NOT NULL,    -- Messy incoming ticket text
  cleaned_summary TEXT,         -- AI-standardized 1-line summary
  category TEXT,                -- 'Billing', 'Technical', 'Account Access', 'Refund'
  urgency TEXT,                 -- 'Low', 'Medium', 'High', 'Critical'
  sentiment TEXT,               -- 'Positive', 'Neutral', 'Negative'
  status TEXT DEFAULT 'Open',   -- 'Open', 'In Progress', 'Resolved', 'Escalated'
  sla_target_hours INT,
  resolution_hours NUMERIC(6,2),
  sla_met BOOLEAN,
  is_test BOOLEAN NOT NULL DEFAULT FALSE
);