DROP TABLE IF EXISTS public.support_tickets;

CREATE TABLE public.support_tickets(
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  customer_id BIGINT REFERENCES public.customers(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  resolved_at TIMESTAMPTZ,
  channel TEXT NOT NULL CHECK (channel IN ('Email', 'Chat', 'Phone', 'WhatsApp', 'Web Form')),
  status TEXT NOT NULL DEFAULT ('Open') CHECK (status IN ('Open', 'In Progress', 'Resolved', 'Closed')),
  raw_message TEXT NOT NULL,
  cleaned_summary TEXT, 
  category TEXT CHECK (category IN ('Billing', 'Technical', 'Account', 'Feature Request')),
  urgency TEXT CHECK (urgency IN ('Low', 'Medium', 'High', 'Critical')),
  sentiment TEXT CHECK (sentiment IN ('Positive', 'Neutral', 'Negative')),

  CONSTRAINT chk_valid_resolution_time CHECK (
    resolved_at IS NULL
    OR 
    resolved_at >= created_at
  )
);

CREATE INDEX idx_support_tickets_customer_id ON public.support_tickets(customer_id);