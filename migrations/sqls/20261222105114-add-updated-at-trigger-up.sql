/*
  Currently, keeping a record's 'last updated' timestamp correct relies on every bit of code (and every data fix) that
  updates it remembering to also set `date_updated`, `updated_at` or `modified_at`. When this is missed the timestamp
  becomes inaccurate.

  To resolve this, we are moving the responsibility to the database. This migration

  - adds an `updated_at` column to the tables in the `crm` schema that are missing one
  - creates a trigger function for each of the 'last updated' column names we use
  - adds a `BEFORE UPDATE` trigger to every table in the `crm` and `crm_v2` schemas (except those we have chosen to exclude) that
    sets the relevant column to the current timestamp whenever a record is updated

  If an update explicitly sets the 'last updated' column, for example, a data fix that needs it to be a specific value,
  the trigger will leave that value as is.
*/

BEGIN;

-- 1. Add an `updated_at` column to the tables that don't have a 'last updated' column
ALTER TABLE crm.entity_roles ADD COLUMN updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP;
ALTER TABLE crm.roles ADD COLUMN updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP;
ALTER TABLE crm.verification ADD COLUMN updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP;
ALTER TABLE crm.verification_documents ADD COLUMN updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP;

-- 2. Create a trigger function for each of the 'last updated' column names we use. If the column is unchanged we assume
-- the update didn't set it, so we set it to now. Otherwise, we keep the value the update explicitly set.
CREATE OR REPLACE FUNCTION crm.set_date_updated()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.date_updated IS NOT DISTINCT FROM OLD.date_updated THEN
    NEW.date_updated := NOW();
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION crm.set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.updated_at IS NOT DISTINCT FROM OLD.updated_at THEN
    NEW.updated_at := NOW();
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION crm.set_modified_at()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.modified_at IS NOT DISTINCT FROM OLD.modified_at THEN
    NEW.modified_at := NOW();
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION crm_v2.set_date_updated()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.date_updated IS NOT DISTINCT FROM OLD.date_updated THEN
    NEW.date_updated := NOW();
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- 3. Add a trigger to each table in the `crm` and `crm_v2` schemas that has a 'last updated' column, excluding those we
-- don't want one on. The trigger is named after the column, for example, `set_date_updated`, and calls the matching
-- function.
DO $$
DECLARE
  target RECORD;
BEGIN
  FOR target IN
    SELECT
      c.table_schema,
      c.table_name,
      c.column_name
    FROM
      information_schema.columns c
    INNER JOIN
      information_schema.tables t
      ON t.table_schema = c.table_schema
      AND t.table_name = c.table_name
    WHERE
      c.table_schema IN ('crm', 'crm_v2')
      AND t.table_type = 'BASE TABLE'
      AND c.column_name IN ('date_updated', 'updated_at', 'modified_at')
      AND c.table_name <> 'migrations'
  LOOP
    EXECUTE format(
      'CREATE TRIGGER set_%1$s BEFORE UPDATE ON %2$I.%3$I FOR EACH ROW EXECUTE FUNCTION %2$I.set_%1$s()',
      target.column_name,
      target.table_schema,
      target.table_name
    );
  END LOOP;
END
$$;

COMMIT;
