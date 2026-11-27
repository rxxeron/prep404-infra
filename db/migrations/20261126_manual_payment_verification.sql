-- Manual bKash / Nagad Payment Accounts, TrxID Verification Audit Columns & Indexes
-- Created: 2026-11-26

ALTER TABLE public.payment_transactions
  ADD COLUMN IF NOT EXISTS reviewed_by_email text,
  ADD COLUMN IF NOT EXISTS reviewed_at timestamptz,
  ADD COLUMN IF NOT EXISTS review_note text;

CREATE INDEX IF NOT EXISTS idx_payment_transactions_status_created
  ON public.payment_transactions (status, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_payment_transactions_trx_lower
  ON public.payment_transactions (lower(provider_trx_id));

INSERT INTO public.app_remote_config (config_key, config_value, description)
VALUES (
  'manual_payment_accounts',
  '{
    "bkashNumber": "",
    "bkashAccountType": "Send Money (Personal)",
    "nagadNumber": "",
    "nagadAccountType": "Send Money (Personal)",
    "instructions": "1. Open your bKash or Nagad app and choose Send Money.\n2. Send the exact plan fee to our official number shown below.\n3. Copy the Transaction ID (TrxID) from the confirmation SMS/screen.\n4. Enter your sender mobile number and TrxID below, then submit for verification."
  }'::jsonb,
  'Official bKash/Nagad receiving accounts and manual payment instructions for web checkout'
)
ON CONFLICT (config_key) DO NOTHING;
