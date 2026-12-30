/*
  https://eaflood.atlassian.net/browse/WATER-5990

  We have a lot of issues with the legacy service and some of the ways it does things. Top of the list is how external
  users are linked to companies.

  We understand the idea was that when a user first registers a licence, they are in fact taking ownership of the
  'company' it is linked to. Then, should they wish to register more licences for the same 'company', they can do so
  without the need for additional security codes.

  If it truly worked that way, we'd have the scope for automatically linking users to licences as they are renewed
  within the service (renewing generates a 'new' licence). But it doesn't.

  The reason is rather than linking by `company_id` when the first licence is registered, instead the previous team
  opted to just copy the company name into a `crm.entity` record.

  These frequently change, which makes this useless for knowing exactly which 'company' an external user is the 'primary
  user' for. It makes the rest of the behaviour and functionality around 'company' in the external service pointless.

  So, our first step in improving the situation is capturing the `company_id` of the `crm_v2.companies` record the first
  licence is linked to. As we are developing the migrated versions of the 'Add licence' and 'Confirm licence' journeys,
  we'll ensure that it is recorded.
*/

ALTER TABLE crm.entity ADD COLUMN IF NOT EXISTS company_id UUID DEFAULT NULL;
