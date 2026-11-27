-- Align ai_fleet_nodes with active Cloudflare Tunnel Lab PCs + labpc26
-- Created: 2026-11-26

-- Ensure labpc26 is registered at highest priority (100)
INSERT INTO public.ai_fleet_nodes (name, base_url, preferred_model, is_enabled, priority)
VALUES ('labpc26', 'https://labpc26.benchly.live', 'gemma4:12b', true, 100)
ON CONFLICT (name) DO UPDATE SET
  base_url = EXCLUDED.base_url,
  is_enabled = true,
  priority = GREATEST(public.ai_fleet_nodes.priority, 100);

-- Keep active Cloudflare Tunnel Lab PCs enabled; disable unprovisioned numbers
-- so prep404-ai-service does not probe non-existent hostnames every 30s.
UPDATE public.ai_fleet_nodes
SET is_enabled = (
  name IN (
    'labpc1', 'labpc2', 'labpc10', 'labpc11',
    'labpc21', 'labpc22', 'labpc23', 'labpc24', 'labpc25',
    'labpc26', 'labpc27', 'labpc28', 'labpc30', 'labpc31'
  )
)
WHERE name ~ '^labpc[0-9]*$';
