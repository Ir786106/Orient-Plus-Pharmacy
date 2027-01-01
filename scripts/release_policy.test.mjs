import {test} from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import {parseVersion,version,buildNumber,assertRevision} from './native_version.mjs';
import {config,describeArtifact} from './native_build.mjs';
import {verifyManifest,verifyBundle,checksumText} from './verify_native_artifacts.mjs';
import {releaseAuthorization,requireRun,requireMainHistory,requireJobs,releaseLookup,existingDecision,publishOnce} from './release_policy.mjs';

const revision='a'.repeat(64), other='b'.repeat(64), repository='Ir786106/Orient-Plus-Pharmacy';
const tag='v'+version+'-demo', ref='refs/tags/'+tag;
const trigger={eventName:'push',repository,ref,revision,actor:'Ir786106',triggeringActor:'Ir786106',event:{repository:{full_name:repository},sender:{login:'Ir786106'},ref,created:true,deleted:false,forced:false}};
const assets=[{name:'app.apk',size:10,sha256:'c'.repeat(64)},{name:'app.zip',size:20,sha256:'d'.repeat(64)}];
const expected={tag,revision,resolvedTag:revision,assets};
const published={tag_name:tag,draft:false,prerelease:true,assets:assets.map(a=>({name:a.name,size:a.size,state:'uploaded',digest:'sha256:'+a.sha256}))};
const run={id:123,run_attempt:1,workflow_id:42,head_sha:revision,event:'push',head_branch:'development/phase-6',head_repository:{full_name:repository},status:'completed',conclusion:'success'};
const criteria={workflowId:42,revision,repository};

test('ordinary development push cannot publish even when a release exists',()=>{
  const branch='refs/heads/development/phase-6';
  assert.throws(()=>releaseAuthorization({...trigger,ref:branch,event:{...trigger.event,ref:branch}}),/Tag must/);
});
test('intentional new demo or beta tag matches compiled version',()=>{
  assert.equal(releaseAuthorization(trigger),tag);
  const beta='refs/tags/v'+version+'-beta.2';
  assert.equal(releaseAuthorization({...trigger,ref:beta,event:{...trigger.event,ref:beta}}),beta.slice(10));
  assert.equal(existingDecision(null,expected),'create');
});
test('unauthorized trigger, stable release, mismatched version, forced tag rejected',()=>{
  for(const bad of [{...trigger,eventName:'pull_request'},{...trigger,event:{...trigger.event,forced:true}},
    {...trigger,repository:'other/repo'},{...trigger,actor:'other'},{...trigger,triggeringActor:'other'},{...trigger,event:{...trigger.event,created:false}}])
    assert.throws(()=>releaseAuthorization(bad));
  for(const bad of ['refs/tags/v99.0.0-demo','refs/tags/v'+version]){
    assert.throws(()=>releaseAuthorization({...trigger,ref:bad,event:{...trigger.event,ref:bad}}));
  }
});
test('first release succeeds and identical repeat does not create twice',async()=>{
  let current=null, creates=0;
  const service={lookup:async()=>current,resolveTag:async()=>revision,create:async()=>{creates++;current=published;}};
  assert.equal(await publishOnce(service,expected),'published');
  assert.equal(await publishOnce(service,expected),'already-published');
  assert.equal(creates,1);
});
test('existing tag differs or existing assets do not match: never overwrite',()=>{
  assert.throws(()=>existingDecision(published,{...expected,resolvedTag:other}),/different revision/);
  assert.throws(()=>existingDecision({...published,assets:[...published.assets.slice(0,1)]},expected));
  assert.throws(()=>existingDecision({...published,draft:true},expected));
  assert.throws(()=>existingDecision({...published,assets:published.assets.map(a=>({...a,digest:'sha256:wrong'}))},expected));
});
test('API error is not interpreted as no release',()=>{
  assert.equal(releaseLookup(404,null),null);
  assert.equal(releaseLookup(200,published),published);
  for(const code of [401,403,429,500,502])assert.throws(()=>releaseLookup(code,null));
  assert.throws(()=>releaseLookup(200,{}));
});
test('API error cannot call create',async()=>{
  let created=false;
  await assert.rejects(publishOnce({lookup:async()=>{throw Error('API failed');},resolveTag:async()=>revision,create:async()=>{created=true;}},expected));
  assert.equal(created,false);
});
test('concurrent create rejected by service; retry is no-op, not overwrite',async()=>{
  let current=null,creates=0;
  const service={lookup:async()=>current,resolveTag:async()=>revision,create:async()=>{
    if(current)throw Error('Conflicting create'); creates++;current=published;
  }};
  const settled=await Promise.allSettled([publishOnce(service,expected),publishOnce(service,expected)]);
  assert.equal(creates,1);
  assert.equal(settled.filter(x=>x.status==='fulfilled').length,1);
  assert.equal(await publishOnce(service,expected),'already-published');
});
test('missing or failed verification job or workflow prevents release',()=>{
  assert.equal(requireRun(run,criteria),run);
  for(const bad of [null,{...run,conclusion:'failure'},{...run,head_sha:other},{...run,event:'pull_request'},
    {...run,workflow_id:43},{...run,head_branch:'main'},{...run,head_repository:{full_name:'fork/repo'}}])
    assert.throws(()=>requireRun(bad,criteria));
  assert.doesNotThrow(()=>requireJobs([{name:'verify',status:'completed',conclusion:'success'}],['verify']));
  assert.throws(()=>requireJobs([],['verify']));
  assert.throws(()=>requireJobs([{name:'verify',status:'completed',conclusion:'failure'}],['verify']));
});
test('version comes from numeric Flutter manifest and invalid input fails closed',()=>{
  assert.deepEqual(parseVersion('name: test\nversion: 0.8.0+80\n'),{version:'0.8.0',buildNumber:'80'});
  for(const bad of ['version: 0.8.0','version: 0.8.0+0','version: 0.8.0+999999','version: 00.8.0+80','version: 0.8.0+80\nversion: 0.8.1+81'])assert.throws(()=>parseVersion(bad));
  assert.equal(assertRevision('a'.repeat(40)),'a'.repeat(40));assert.equal(assertRevision(revision),revision);
  assert.throws(()=>assertRevision('a'.repeat(50)));
  assert.ok(version && buildNumber);
});
function fixture(t){
  const dir=fs.mkdtempSync(path.join(os.tmpdir(),'orient-release-fixture-'));
  // Remove only a newly-created test fixture beneath the OS temp directory.
  t.after(()=>{
    const target=fs.realpathSync(dir), parent=fs.realpathSync(os.tmpdir());
    if(path.dirname(target)!==parent || !path.basename(target).startsWith('orient-release-fixture-'))throw Error('Unexpected fixture directory');
    fs.rmSync(target,{recursive:true,force:true});
  });
  fs.mkdirSync(path.join(dir,'checksums'));
  for(const platform of ['android','windows']){
    const c=config('unified',platform), file=path.join(dir,platform,c.file);
    fs.mkdirSync(path.dirname(file));fs.writeFileSync(file,'fake bytes for fixture only: '+platform);
    const m=describeArtifact(file,c,revision,'fixture');
    fs.writeFileSync(path.join(dir,'checksums','unified-'+platform+'.json'),JSON.stringify(m));
    fs.writeFileSync(path.join(dir,'checksums','unified-'+platform+'.sha256'),m.sha256+'  '+c.file+'\n');
  }
  const m=verifyManifest(dir,revision);
  fs.writeFileSync(path.join(dir,'BUILD_MANIFEST.json'),JSON.stringify(m));
  fs.writeFileSync(path.join(dir,'SHA256SUMS.txt'),checksumText(m));
  return dir;
}
test('mixed platform source revisions rejected',t=>{
  const dir=fixture(t), f=path.join(dir,'checksums','unified-windows.json');
  const m=JSON.parse(fs.readFileSync(f));m.sourceRevision=other;fs.writeFileSync(f,JSON.stringify(m));
  assert.throws(()=>verifyBundle(dir,revision),/manifest mismatch/);
});
test('missing application artifact rejected',t=>{
  const dir=fixture(t);fs.unlinkSync(path.join(dir,'android',config('unified','android').file));
  assert.throws(()=>verifyBundle(dir,revision));
});
test('missing combined manifest rejected',t=>{
  const dir=fixture(t);fs.unlinkSync(path.join(dir,'BUILD_MANIFEST.json'));
  assert.throws(()=>verifyBundle(dir,revision));
});
test('wrong binary or checksum file rejected',t=>{
  const dir=fixture(t);assert.equal(verifyBundle(dir,revision).artifacts.length,2);
  fs.appendFileSync(path.join(dir,'SHA256SUMS.txt'),'wrong');
  assert.throws(()=>verifyBundle(dir,revision),/Combined checksum/);
  fs.appendFileSync(path.join(dir,'windows',config('unified','windows').file),'wrong');
  assert.throws(()=>verifyBundle(dir,revision),/Artifact checksum/);
});

test('release source must be contained in main history',()=>{
  const good={base_commit:{sha:revision},merge_base_commit:{sha:revision},behind_by:0,status:'ahead'};
  assert.doesNotThrow(()=>requireMainHistory(good,revision));
  assert.doesNotThrow(()=>requireMainHistory({...good,status:'identical'},revision));
  for(const bad of [null,{...good,behind_by:1},{...good,status:'diverged'},
    {...good,merge_base_commit:{sha:other}},{...good,base_commit:{sha:other}}])
    assert.throws(()=>requireMainHistory(bad,revision),/main history/);
});

test('aggregate Flutter gate and every matrix job are individually required',()=>{
  const names=['flutter','flutter (admin_app)','flutter (customer_app)','flutter (orient_plus_app)'];
  const jobs=names.map(name=>({name,status:'completed',conclusion:'success'}));
  assert.doesNotThrow(()=>requireJobs(jobs,names));
  for(const name of names){
    assert.throws(()=>requireJobs(jobs.filter(j=>j.name!==name),names));
    assert.throws(()=>requireJobs(jobs.map(j=>j.name===name?{...j,conclusion:'failure'}:j),names));
  }
});
