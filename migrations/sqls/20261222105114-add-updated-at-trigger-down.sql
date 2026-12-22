/* Revert the changes made in the up migration */

BEGIN;

-- 1. Drop the `set_date_updated`, `set_updated_at` and `set_modified_at` triggers from every table in the `crm` and `crm_v2` schemas they were added to
DO $$
DECLARE
  target RECORD;
BEGIN
  FOR target IN
    SELECT
      n.nspname AS schema_name,
      c.relname AS table_name,
      t.tgname AS trigger_name
    FROM
      pg_trigger t
    INNER JOIN
      pg_class c
      ON c.oid = t.tgrelid
    INNER JOIN
      pg_namespace n
      ON n.oid = c.relnamespace
    WHERE
      n.nspname IN ('crm', 'crm_v2')
      AND NOT t.tgisinternal
      AND t.tgname IN ('set_date_updated', 'set_updated_at', 'set_modified_at')
  LOOP
    EXECUTE format('DROP TRIGGER IF EXISTS %I ON %I.%I', target.trigger_name, target.schema_name, target.table_name);
  END LOOP;
END
$$;

-- 2. Drop the trigger functions
DROP FUNCTION IF EXISTS crm.set_date_updated();
DROP FUNCTION IF EXISTS crm.set_updated_at();
DROP FUNCTION IF EXISTS crm.set_modified_at();
DROP FUNCTION IF EXISTS crm_v2.set_date_updated();

-- 3. Drop the `updated_at` columns we added
ALTER TABLE crm.entity_roles DROP COLUMN IF EXISTS updated_at;
ALTER TABLE crm.roles DROP COLUMN IF EXISTS updated_at;
ALTER TABLE crm.verification DROP COLUMN IF EXISTS updated_at;
ALTER TABLE crm.verification_documents DROP COLUMN IF EXISTS updated_at;

COMMIT;
