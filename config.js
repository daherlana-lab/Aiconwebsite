// Paste your Supabase Project URL and anon (publishable) key. Never use the service_role key here.
const SUPABASE_URL='YOUR_SUPABASE_URL',SUPABASE_KEY='YOUR_SUPABASE_ANON_KEY';
const sb=supabase.createClient(SUPABASE_URL,SUPABASE_KEY);
const TZ='Asia/Beirut';
const $=s=>document.querySelector(s),$$=s=>[...document.querySelectorAll(s)];
const esc=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const today=()=>new Date().toLocaleDateString('en-CA',{timeZone:TZ});
const fmtT=d=>d?new Date(d).toLocaleTimeString('en-GB',{timeZone:TZ,hour:'2-digit',minute:'2-digit'}):'—';
const fmtD=d=>new Date(d+'T00:00:00').toLocaleDateString('en-GB',{day:'2-digit',month:'short',year:'numeric'});
const dayN=d=>new Date(d+'T00:00:00').toLocaleDateString('en-US',{weekday:'long'});
const hrs=h=>h==null?'—':Math.floor(h)+'h '+String(Math.round((h%1)*60)).padStart(2,'0')+'m';
const hms=ms=>{const s=Math.max(0,Math.floor(ms/1000));return [s/3600|0,(s/60|0)%60,s%60].map(n=>String(n).padStart(2,'0')).join(':')};
function toast(m,bad){const t=document.createElement('div');t.className='toast'+(bad?' bad':'');t.textContent=m;document.body.append(t);setTimeout(()=>t.remove(),3500)}
async function dl(p,n){const {data,error}=await sb.storage.from('report-files').createSignedUrl(p,120,{download:n});if(error)return toast(error.message,1);const a=document.createElement('a');a.href=data.signedUrl;a.click()}
document.addEventListener('click',e=>{const b=e.target.closest('[data-dl]');if(b)dl(b.dataset.dl,b.dataset.n)});
const FLD=[['Tasks completed','tasks_completed'],['Description of work','work_description'],['Tasks in progress','tasks_in_progress'],['Challenges','challenges'],['Planned for next day','tasks_next_day'],['Links','links'],['Additional notes','notes']];
const link=v=>esc(v).replace(/(https?:\/\/[^\s]+)/g,'<a href="$1" target="_blank" rel="noopener">$1</a>');
function repHTML(r){const f=r.files||[];return FLD.filter(([,k])=>r[k]).map(([l,k])=>`<div class="fld"><b>${l}</b><p>${link(r[k])}</p></div>`).join('')+(f.length?`<div class="fld"><b>Attachments</b><div class="chips">${f.map(x=>`<button class="chip" data-dl="${esc(x.path)}" data-n="${esc(x.name)}">Download ${esc(x.name)}</button>`).join('')}</div></div>`:'')}
