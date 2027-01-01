import fs from 'node:fs';
import path from 'node:path';
import {createHash} from 'node:crypto';
import {spawnSync} from 'node:child_process';
import {version} from './native_version.mjs';
import {verifyBundle} from './verify_native_artifacts.mjs';
import {releaseAuthorization,requireRun,requireMainHistory,requireJobs,releaseLookup,publishOnce} from './release_policy.mjs';

const repository=process.env.GITHUB_REPOSITORY;
const revision=process.env.GITHUB_SHA;
const token=process.env.GH_TOKEN;
if(!token)throw Error('Release job token missing');
const event=JSON.parse(fs.readFileSync(process.env.GITHUB_EVENT_PATH,'utf8'));
const tag=releaseAuthorization({eventName:process.env.GITHUB_EVENT_NAME,repository,
  ref:process.env.GITHUB_REF,event,revision,actor:process.env.GITHUB_ACTOR,
  triggeringActor:process.env.GITHUB_TRIGGERING_ACTOR});
const git=spawnSync('git',['rev-parse','HEAD'],{encoding:'utf8'});
if(git.status!==0 || git.stdout.trim()!==revision)throw Error('Release checkout mismatch');

async function request(endpoint, accept='application/vnd.github+json'){
  // The fixed API origin and validated repository/tag/run IDs prevent token forwarding.
  return fetch('https://api.github.com/repos/'+repository+endpoint,{
    headers:{Authorization:'Bearer '+token,Accept:accept,'X-GitHub-Api-Version':'2022-11-28'},
    signal:AbortSignal.timeout(120000)
  });
}
async function json(endpoint){
  const response=await request(endpoint);
  if(!response.ok)throw Error('GitHub API request failed ('+response.status+'): '+endpoint);
  return response.json();
}
async function resolveTag(){
  let object=(await json('/git/ref/tags/'+encodeURIComponent(tag))).object;
  for(let n=0;object?.type==='tag'&&n<5;n++){
    if(!/^(?:[0-9a-f]{40}|[0-9a-f]{64})$/.test(object.sha))throw Error('Invalid tag object');
    object=(await json('/git/tags/'+object.sha)).object;
  }
  if(object?.type!=='commit'||object.sha!==revision)throw Error('Release tag is not the exact verified source');
  return object.sha;
}
async function exactRun(workflow, jobs, selectedId){
  const info=await json('/actions/workflows/'+workflow);
  const criteria={workflowId:info.id, revision, repository};
  let run;
  if(selectedId!==undefined){
    if(!/^[1-9]\d*$/.test(selectedId))throw Error('Invalid selected run id');
    run=requireRun(await json('/actions/runs/'+selectedId),criteria);
  }else{
    const results=await json('/actions/workflows/'+workflow+'/runs?head_sha='+revision+
      '&branch=development%2Fphase-6&event=push&status=success&per_page=100');
    const matches=results.workflow_runs.filter(r=>r.head_sha===revision&&r.workflow_id===info.id&&r.conclusion==='success');
    if(!matches.length)throw Error('No exact successful '+workflow+' run');
    run=requireRun(matches[0],criteria);
  }
  const result=await json('/actions/runs/'+run.id+'/attempts/'+run.run_attempt+'/jobs?per_page=100');
  requireJobs(result.jobs,jobs);
  return run;
}
const verificationJobs=['security','dart','flutter','flutter (admin_app)','flutter (customer_app)','flutter (orient_plus_app)','database','transactional'];
const nativeJobs=['unified-android','unified-windows','verify'];
await resolveTag();
requireMainHistory(await json('/compare/'+revision+'...main'),revision);
const verification=await exactRun('local-verification.yml',verificationJobs,
  process.argv[2]==='publish'?process.env.VERIFICATION_RUN:undefined);
const native=await exactRun('application-builds.yml',nativeJobs,
  process.argv[2]==='publish'?process.env.NATIVE_RUN:undefined);
const suffix=version+'-'+revision+'-'+native.run_attempt;
const names=['OrientPlus-unified-android-'+suffix,'OrientPlus-unified-windows-'+suffix,'OrientPlus-verified-manifest-'+suffix];
const artifacts=await json('/actions/runs/'+native.id+'/artifacts?per_page=100');
for(const name of names){
  if(artifacts.artifacts.filter(a=>a.name===name && !a.expired && a.size_in_bytes>0).length!==1)
    throw Error('Missing, ambiguous or expired verified artifact: '+name);
}
if(process.argv[2]==='select'){
  fs.appendFileSync(process.env.GITHUB_OUTPUT,
    ['native_run='+native.id,'verification_run='+verification.id,'suffix='+suffix].join('\n')+'\n');
}else if(process.argv[2]==='publish'){
  if(process.env.ARTIFACT_SUFFIX!==suffix)throw Error('Native run attempt changed; rerun authorization');
  const manifest=verifyBundle('dist',revision);
  const notes=path.join('dist','RELEASE_NOTES.md');
  fs.writeFileSync(notes,'# Orient Plus Pharmacy '+tag+'\nSource revision: '+revision+
    '\nSynthetic demonstration only. Debug/test-signed APK; unsigned Windows portable app. '+
    'Installation and device launch not tested. Not approved for clinical use or real pharmacy transactions.\n',{flag:'wx'});
  const installation=path.join('dist','INSTALLATION_GUIDE.md');
  fs.writeFileSync(installation,'# Orient Plus Pharmacy '+tag+' - installation\n'+
    'Exact source: '+revision+'\nCompare downloaded packages against SHA256SUMS.txt and BUILD_MANIFEST.json before use.\n'+
    'Android: install the debug APK on an authorized test device only; follow normal OS installation permissions.\n'+
    'Windows: extract the entire portable ZIP into a fresh version-specific folder and open orient_plus_app.exe; retain DLLs and data together. No setup installer is supplied.\n'+
    'Both packages are synthetic demonstration software; Windows is unsigned. Do not bypass platform protections, enter real patient/payment data or perform clinical fulfillment. Device installation and manual acceptance are not guaranteed.\n',{flag:'wx'});
  const paths=[...manifest.artifacts.map(m=>path.join('dist',m.path)),path.join('dist','SHA256SUMS.txt'),
    path.join('dist','BUILD_MANIFEST.json'),notes,installation];
  const assets=paths.map(file=>{
    const bytes=fs.readFileSync(file);
    return {name:path.basename(file),size:bytes.length,sha256:createHash('sha256').update(bytes).digest('hex')};
  });
  async function lookup(){
    const response=await request('/releases/tags/'+encodeURIComponent(tag));
    const release=releaseLookup(response.status,response.status===200?await response.json():null);
    if(release===null)return null;
    // Older releases may lack server digest metadata; hash downloaded bytes instead.
    for(const a of release.assets){
      if(a.digest)continue;
      if(!Number.isSafeInteger(a.id))throw Error('Invalid release asset id');
      const binary=await request('/releases/assets/'+a.id,'application/octet-stream');
      if(!binary.ok)throw Error('Existing asset download failed');
      const bytes=Buffer.from(await binary.arrayBuffer());
      if(bytes.length!==a.size)throw Error('Existing asset size mismatch');
      a.digest='sha256:'+createHash('sha256').update(bytes).digest('hex');
    }
    return release;
  }
  const result=await publishOnce({lookup,resolveTag,create:async()=>{
    const command=spawnSync('gh',['release','create',tag,...paths,'--repo',repository,
      '--verify-tag','--prerelease','--title','Orient Plus Pharmacy '+tag,'--notes-file',notes],
      {stdio:'inherit'});
    if(command.status!==0||command.error)throw Error('Release creation failed; no existing assets replaced');
  }},{tag,revision,assets});
  console.log(result+' '+tag+' at '+revision);
}else throw Error('Expected select or publish');
