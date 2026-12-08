ALTER TABLE crm.verification
  DROP COLUMN IF EXISTS user_id,
  ALTER COLUMN entity_id SET NOT NULL,
  ALTER COLUMN company_entity_id SET NOT NULL;
