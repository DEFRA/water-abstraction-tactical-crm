/*
 This migration makes the entity_id and company_entity_id columns nullable, and adds a user_id column to the
 verification table so a verification can be linked directly to the user
 */

ALTER TABLE crm.verification
  ALTER COLUMN entity_id DROP NOT NULL,
  ALTER COLUMN company_entity_id DROP NOT NULL,
  ADD COLUMN IF NOT EXISTS user_id UUID DEFAULT NULL;
