import { createClient } from 'npm:@supabase/supabase-js@2';

type Job = { id: string; kind: string; filters: Record<string, unknown> };
const encoder = new TextEncoder();
const csvSafe = (value: unknown) => {
  let text = value == null ? '' : typeof value === 'object' ? JSON.stringify(value) : String(value);
  if (/^[=+\-@\t\r]/.test(text)) text = `'${text}`;
  return `"${text.replaceAll('"', '""')}"`;
};
const toCsv = (headers: string[], rows: Record<string, unknown>[]) =>
  '\ufeff' + [headers, ...rows.map((row) => headers.map((key) => row[key]))]
    .map((row) => row.map(csvSafe).join(',')).join('\r\n');
const sha256 = async (bytes: Uint8Array) => {
  const hash = await crypto.subtle.digest('SHA-256', bytes);
  return [...new Uint8Array(hash)].map((x) => x.toString(16).padStart(2, '0')).join('');
};
const response = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } });

Deno.serve(async (request) => {
  if (request.method !== 'POST') return response({ error: 'method_not_allowed' }, 405);
  const expected = Deno.env.get('PORTAL_EXPORT_WORKER_SECRET');
  if (!expected || request.headers.get('x-portal-export-worker-secret') !== expected) return response({ error: 'unauthorized' }, 401);
  const url = Deno.env.get('SUPABASE_URL');
  const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  if (!url || !serviceKey) return response({ error: 'server_misconfigured' }, 500);
  const admin = createClient(url, serviceKey, { auth: { persistSession: false } });

  const { data: candidate, error: queryError } = await admin.from('portal_export_jobs')
    .select('id,kind,filters').eq('status','queued').order('created_at').limit(1).maybeSingle();
  if (queryError) return response({ error: 'queue_read_failed' }, 500);
  if (!candidate) return response({ processed: false });
  const job = candidate as Job;
  const { data: claimed, error: claimError } = await admin.from('portal_export_jobs')
    .update({ status: 'running', started_at: new Date().toISOString(), error_code: null })
    .eq('id', job.id).eq('status','queued').select('id').maybeSingle();
  if (claimError || !claimed) return response({ processed: false, reason: 'already_claimed' }, 409);

  try {
    let content: string;
    let contentType: string;
    let rowCount = 0;
    let filename: string;
    if (job.kind === 'curation_bundle_json') {
      const { data, error } = await admin.from('curation_releases')
        .select('bundle_version,schema_version,payload,checksum,published_at').order('bundle_version',{ascending:false}).limit(1).maybeSingle();
      if (error) throw new Error('source_read_failed');
      content = JSON.stringify(data ?? { error: 'no_published_bundle' }, null, 2);
      rowCount = data ? 1 : 0; filename = 'curation-bundle.json'; contentType = 'application/json';
    } else {
      const { headers, rows } = await buildCsv(admin, job);
      content = toCsv(headers, rows); rowCount = rows.length; filename = `${job.kind}.csv`; contentType = 'text/csv; charset=utf-8';
    }
    if (rowCount > 100000) throw new Error('row_limit_exceeded');
    const bytes = encoder.encode(content);
    const path = `${job.id}/${filename}`;
    const { error: uploadError } = await admin.storage.from('portal-exports').upload(path, bytes, { contentType, upsert: false });
    if (uploadError) throw new Error('storage_upload_failed');
    const checksum = await sha256(bytes);
    const { error: finishError } = await admin.rpc('portal_export_worker_finish', {
      p_job_id: job.id, p_status: 'ready', p_row_count: rowCount,
      p_storage_path: path, p_checksum: checksum, p_error_code: null,
    });
    if (finishError) {
      await admin.storage.from('portal-exports').remove([path]);
      throw new Error('job_finalize_failed');
    }
    return response({ processed: true, job_id: job.id, status: 'ready', row_count: rowCount });
  } catch (error) {
    const code = error instanceof Error ? error.message : 'worker_failed';
    await admin.rpc('portal_export_worker_finish', {
      p_job_id: job.id, p_status: 'failed', p_row_count: null,
      p_storage_path: null, p_checksum: null, p_error_code: code.slice(0,80),
    });
    return response({ processed: true, job_id: job.id, status: 'failed', error_code: code }, 500);
  }
});

async function buildCsv(admin: any, job: Job) {
  if (job.kind === 'dashboard_csv') {
    const from = typeof job.filters.from === 'string' ? job.filters.from : new Date(Date.now()-29*86400000).toISOString().slice(0,10);
    const to = typeof job.filters.to === 'string' ? job.filters.to : new Date().toISOString().slice(0,10);
    const fromTime = Date.parse(`${from}T00:00:00Z`); const toTime = Date.parse(`${to}T00:00:00Z`);
    if (!Number.isFinite(fromTime)||!Number.isFinite(toTime)||fromTime>toTime||toTime-fromTime>364*86400000) throw new Error('invalid_dashboard_window');
    const { data: summary, error } = await admin.rpc('portal_dashboard_summary',{p_from:from,p_to:to});
    if (error) throw new Error('dashboard_read_failed');
    const cards = (summary?.cards ?? []) as Record<string,unknown>[];
    const rows:Record<string,unknown>[] = cards.map((card)=>({...card,record_type:'card',metric:card.id}));
    for(const metric of ['disputes_active','alerts_created','alerts_seen','portal_actions','verifications_decided','stock_updates']){
      const {data,error}=await admin.rpc('portal_dashboard_timeseries',{p_metric:metric,p_from:from,p_to:to,p_bucket:'day'});
      if(error)throw new Error('dashboard_series_failed');
      for(const point of (data??[]) as Record<string,unknown>[]){rows.push({...point,record_type:'series',metric});}
    }
    if(rows.length>100000)throw new Error('row_limit_exceeded');
    return { headers:['record_type','metric','bucket_start','value','numerator','denominator','coverage_pct','suppressed','suppressed_groups','min_group_size','window','eligible_definition'], rows };
  }
  if (job.kind === 'directory_csv') {
    const data=await readAll(admin,'pharmacies','id,name,name_ar,address,address_ar,phone,is_verified,created_at','name');
    const hours=await readAll(admin,'pharmacy_hours','pharmacy_id,days,night_duty');
    const hoursByPharmacy=new Map(hours.map((row)=>[row.pharmacy_id,row]));
    const rows=data.map((row)=>({...row,business_phone:row.phone,hours:hoursByPharmacy.get(row.id)??null}));
    return {headers:['id','name','name_ar','address','address_ar','business_phone','is_verified','created_at','hours'],rows};
  }
  if (job.kind === 'catalogue_quality_csv') {
    const data=await readAll(admin,'catalogue_quality_metrics','metric_key,metric_value,denominator,share,measured,build_id,created_at','metric_key');
    const issues=await readAll(admin,'catalogue_issues','id,build_id,medicine_id,issue_type,severity,status,created_at,updated_at','created_at');
    const rows=[...data.map((row)=>({...row,record_type:'metric'})),...issues.map((row)=>({...row,record_type:'issue'}))];
    if(rows.length>100000)throw new Error('row_limit_exceeded');
    return {headers:['record_type','id','build_id','medicine_id','issue_type','severity','status','metric_key','metric_value','denominator','share','measured','created_at','updated_at'],rows};
  }
  if (job.kind === 'audit_csv') {
    const data=await readAll(admin,'portal_audit_log','occurred_at,actor_name,actor_role,action,entity_type,outcome','occurred_at');
    return {headers:['occurred_at','actor_name','actor_role','action','entity_type','outcome'],rows:data};
  }
  throw new Error('unsupported_export_kind');
}

async function readAll(admin:any,table:string,columns:string,orderBy?:string):Promise<Record<string,any>[]> {
  const rows:Record<string,any>[]=[];
  for(let offset=0;offset<=100000;offset+=1000){
    let query=admin.from(table).select(columns);
    if(orderBy)query=query.order(orderBy,{ascending:true});
    const {data,error}=await query.range(offset,Math.min(offset+999,100000));
    if(error)throw new Error('source_read_failed');
    rows.push(...(data??[]));
    if(rows.length>100000)throw new Error('row_limit_exceeded');
    if((data??[]).length<1000)return rows;
  }
  return rows;
}
