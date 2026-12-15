-- Permit the explicitly labelled application-only simulation asset.
-- Existing genuine-USDT metadata values remain valid. No records are rewritten.
BEGIN;
ALTER TABLE public.simulation_credits
  DROP CONSTRAINT IF EXISTS simulation_credits_asset_check;
ALTER TABLE public.simulation_credits
  ADD CONSTRAINT simulation_credits_asset_check
  CHECK (asset IN ('USDT', 'FUSDT-SIM'));

ALTER TABLE public.simulation_credits
  DROP CONSTRAINT IF EXISTS simulation_credits_network_check;
ALTER TABLE public.simulation_credits
  ADD CONSTRAINT simulation_credits_network_check
  CHECK (network IN ('TRON_MAINNET', 'TRON_MAINNET_SIMULATION'));

ALTER TABLE public.simulation_credits
  DROP CONSTRAINT IF EXISTS simulation_credits_status_check;
ALTER TABLE public.simulation_credits
  ADD CONSTRAINT simulation_credits_status_check
  CHECK (status = 'SIMULATED');

ALTER TABLE public.simulation_credits
  DROP CONSTRAINT IF EXISTS simulation_credits_spendable_check;
ALTER TABLE public.simulation_credits
  ADD CONSTRAINT simulation_credits_spendable_check
  CHECK (spendable = false);

ALTER TABLE public.simulation_credits
  DROP CONSTRAINT IF EXISTS simulation_credits_is_on_chain_check;
ALTER TABLE public.simulation_credits
  ADD CONSTRAINT simulation_credits_is_on_chain_check
  CHECK (is_on_chain = false);
COMMIT;
