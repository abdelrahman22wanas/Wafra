import { createClient } from 'npm:@supabase/supabase-js@2';

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, apikey, content-type',
};
const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, 'Content-Type': 'application/json' } });

Deno.serve(async (request) => {
  if (request.method === 'OPTIONS') return new Response('ok', { headers: cors });
  if (request.method !== 'POST') return json({ error: 'method_not_allowed' }, 405);
  const authorization = request.headers.get('Authorization');
  if (!authorization?.startsWith('Bearer ')) return json({ error: 'unauthorized' }, 401);
  const url = Deno.env.get('SUPABASE_URL');
  const anonKey = Deno.env.get('SUPABASE_ANON_KEY');
  const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  if (!url || !anonKey || !serviceKey) return json({ error: 'server_misconfigured' }, 500);

  let payload: { job_id?: string; request_id?: string };
  try { payload = await request.json(); } catch { return json({ error: 'invalid_json' }, 400); }
  if (!payload.job_id || !/^[0-9a-f-]{36}$/i.test(payload.job_id) || !payload.request_id || !/^[0-9a-f-]{36}$/i.test(payload.request_id)) {
    return json({ error: 'invalid_request' }, 400);
  }

  const userClient = createClient(url, anonKey, { global: { headers: { Authorization: authorization } }, auth: { persistSession: false } });
  const { data: authData, error: authError } = await userClient.auth.getUser();
  if (authError || !authData.user) return json({ error: 'unauthorized' }, 401);
  const { data: authorized, error: authorizeError } = await userClient.rpc('portal_export_authorize', {
    p_job_id: payload.job_id,
    p_request_id: payload.request_id,
  });
  if (authorizeError) return json({ error: 'download_not_authorized' }, 403);
  const row = Array.isArray(authorized) ? authorized[0] : authorized;
  if (!row?.storage_path) return json({ error: 'export_not_ready' }, 409);

  const admin = createClient(url, serviceKey, { auth: { persistSession: false } });
  const { data: signed, error: signedError } = await admin.storage
    .from('portal-exports')
    .createSignedUrl(row.storage_path, 300);
  if (signedError || !signed?.signedUrl) return json({ error: 'signed_url_unavailable' }, 503);
  return json({ signed_url: signed.signedUrl, expires_in: 300 });
});
