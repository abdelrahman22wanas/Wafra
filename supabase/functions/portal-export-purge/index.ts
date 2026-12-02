import { createClient } from 'npm:@supabase/supabase-js@2';

const json = (body: unknown, status=200) => new Response(JSON.stringify(body),{status,headers:{'Content-Type':'application/json'}});
Deno.serve(async (request)=>{
  if(request.method!=='POST')return json({error:'method_not_allowed'},405);
  const expected=Deno.env.get('PORTAL_EXPORT_WORKER_SECRET');
  if(!expected||request.headers.get('x-portal-export-worker-secret')!==expected)return json({error:'unauthorized'},401);
  const url=Deno.env.get('SUPABASE_URL');const key=Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  if(!url||!key)return json({error:'server_misconfigured'},500);
  const admin=createClient(url,key,{auth:{persistSession:false}});
  const {data:jobs,error}=await admin.from('portal_export_jobs').select('id,storage_path').eq('status','ready').lt('expires_at',new Date().toISOString()).limit(500);
  if(error)return json({error:'queue_read_failed'},500);
  let expired=0;
  for(const job of jobs??[]){
    if(job.storage_path){const {error:removeError}=await admin.storage.from('portal-exports').remove([job.storage_path]);if(removeError)continue;}
    const {error:finishError}=await admin.rpc('portal_export_worker_finish',{p_job_id:job.id,p_status:'expired',p_row_count:null,p_storage_path:null,p_checksum:null,p_error_code:null});
    if(!finishError)expired++;
  }
  return json({expired});
});
