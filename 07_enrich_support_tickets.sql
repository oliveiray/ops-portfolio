-- ============================================================================
-- STEP 1: ADD NEW COLUMNS TO SUPPORT_TICKETS
-- ============================================================================
ALTER TABLE public.support_tickets
ADD COLUMN IF NOT EXISTS assigned_agent TEXT,
ADD COLUMN IF NOT EXISTS csat_score SMALLINT CHECK (csat_score BETWEEN 1 AND 5);

-- ============================================================================
-- STEP 2: ASSIGN SUPPORT AGENTS (TIER-2 FOR ESCALATIONS, TIER-1 FOR GENERAL)
-- ============================================================================

UPDATE public.support_tickets
SET assigned_agent = CASE 
  WHEN urgency IN ('Critical', 'High') THEN 
    (ARRAY ['Camila Bittencourt', 'Liam Vance'])[floor(random() * 2 + 1)::int]
  ELSE 
    (ARRAY['Matheus Felix', 'Sofia Patel', 'Lucas Meyer', 'Hannah Brooks'])[floor(random() * 4 + 1)::int]
END;

-- ============================================================================
-- STEP 3: POPULATE CSAT SCORES (ONLY FOR RESOLVED/CLOSED TICKETS, ~85% SURVEY RESPONSE)
-- ============================================================================
UPDATE public.support_tickets
SET csat_score = CASE 
  -- 15% of customers don't fill out the post-ticket survey
  WHEN random() < 0.15 THEN NULL 
  -- Fast resolution (<= 6 hours): mostly 4s and 5s
  WHEN EXTRACT(EPOCH FROM (resolved_at - created_at)) / 3600.0 <= 6 THEN 
    CASE WHEN random() < 0.70 THEN 5 ELSE 4 END 
  -- Slow resolution (> 24 hours) OR negative Billing tickets: mostly 1s, 2s, and 3s
  WHEN EXTRACT(EPOCH FROM (resolved_at - created_at)) / 3600.0 > 24
    OR (category = 'Billing' AND sentiment = 'Negative') THEN
    CASE
      WHEN random() < 0.35 THEN 1
      WHEN random() < 0.75 THEN 2
      ELSE 3
    END
  -- Standard resolution (6–24 hours): mostly 3s and 4s
  ELSE 
    CASE WHEN random() < 0.60 THEN 4 ELSE 3 END
END 
WHERE status IN ('Resolved', 'Closed')
  AND resolved_at IS NOT NULL;