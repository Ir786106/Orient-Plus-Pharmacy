import {test} from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import {config,assertApkMetadata,describeArtifact,runtimeEntries,verifyRuntime} from './native_build.mjs';
import {version,buildNumber} from './native_version.mjs';
import {verifyManifest} from './verify_native_artifacts.mjs';

const revision='a'.repeat(40); // synthetic fixture, not a Git commit
test('one unified app identity and two native output names',()=>{
  const targets=['unified'].flatMap(a=>['android','windows'].map(p=>config(a,p)));
  assert.equal(new Set(targets.map(x=>x.file)).size,2);
  assert.equal(targets[0].id,targets[1].id);
  assert.throws(()=>config('rider','android'));
  assert.throws(()=>config('unified','web'));
});
test('APK metadata rejects wrong ID, version, label and non-debug',()=>{
  const c=config('unified','android');
  const good="package: name='"+c.id+"' versionCode='"+buildNumber+"' versionName='"+version+"'\napplication-label:'"+c.label+"'\napplication-debuggable";
  assert.doesNotThrow(()=>assertApkMetadata(good,c));
  for(const bad of [good.replace(c.id,'other'),good.replace("versionCode='"+buildNumber+"'","versionCode='0'"),good.replace("versionName='"+version+"'","versionName='invalid'"),good.replace(c.label,'other'),good.replace('application-debuggable','')])
    assert.throws(()=>assertApkMetadata(bad,c));
});
test('missing runtime is rejected; no bare EXE accepted',()=>{
  const dir=fs.mkdtempSync(path.join(os.tmpdir(),'orient-test-'));
  assert.equal(runtimeEntries(config('unified','windows')).length,4);
  assert.throws(()=>verifyRuntime(dir,config('unified','windows')));
});
test('manifest checks exact paths, source revision, hashes, and nonempty files',()=>{
  const dir=fs.mkdtempSync(path.join(os.tmpdir(),'orient-test-'));
  fs.mkdirSync(path.join(dir,'checksums'));
  for(const a of ['unified'])for(const p of ['android','windows']){
    const c=config(a,p),file=path.join(dir,p,c.file);
    fs.mkdirSync(path.dirname(file),{recursive:true});
    // Plain text fixture only. This test does not generate an installable artifact.
    fs.writeFileSync(file,'synthetic manifest checksum fixture');
    const m=describeArtifact(file,c,revision,'synthetic fixture');
    fs.writeFileSync(path.join(dir,'checksums',a+'-'+p+'.json'),JSON.stringify(m));
    fs.writeFileSync(path.join(dir,'checksums',a+'-'+p+'.sha256'),m.sha256+'  '+c.file+'\n');
  }
  assert.equal(verifyManifest(dir,revision).artifacts.length,2);
  assert.throws(()=>verifyManifest(dir,'b'.repeat(40)));
  fs.appendFileSync(path.join(dir,'android',config('unified','android').file),'altered');
  assert.throws(()=>verifyManifest(dir,revision));
});
import {launcherPng,launcherIco} from './native_brand.mjs';
test('original launcher icon encodes PNG dimensions and valid ICO directory',()=>{
  const png=launcherPng(48);
  assert.equal(png.readUInt32BE(16),48);
  assert.equal(png.readUInt32BE(20),48);
  assert.throws(()=>launcherPng(0));
  const ico=launcherIco();
  assert.equal(ico.readUInt16LE(2),1);
  assert.equal(ico.readUInt32LE(18),22);
  assert.equal(ico.readUInt32LE(14),ico.length-22);
});
