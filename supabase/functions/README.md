# Export Edge Functions

The export worker and purge job use the same server-only secret. Generate a
random value of at least 32 bytes and set it with Supabase secrets; never add it
to this repository or the portal build:

```sh
supabase secrets set PORTAL_EXPORT_WORKER_SECRET=REPLACE_WITH_GENERATED_VALUE
```

Schedule `POST /functions/v1/portal-export-worker` once per minute with the
`x-portal-export-worker-secret` header. Schedule
`POST /functions/v1/portal-export-purge` daily with the same header. A Supabase
Cron job, `pg_net` webhook, or an external scheduler can make these calls.
These functions have JWT verification disabled because they authenticate with
the separate worker secret.

`portal-export-download` keeps JWT verification enabled. It forwards the
caller’s session to `portal_export_authorize`, then creates a five-minute
signed URL from the private `portal-exports` bucket. The service role key is
read only from the Edge Function environment and never reaches the web client.

After deploying, verify one harmless export end to end: request it in the
portal, confirm the worker marks it ready, download it, and confirm the signed
URL expires. Run the purge against an expired test job before scheduling it on
production data.
