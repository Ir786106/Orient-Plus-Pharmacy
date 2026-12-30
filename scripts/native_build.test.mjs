import {test} from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import {config,assertApkMetadata,describeArtifact,runtimeEntries,verifyRuntime} from './native_build.mjs';
import {verifyManifest} from './verify_native_artifacts.mjs';

const revision='a'.repeat(40); // synthetic fixture, not a Git commit
test('four distinct native output names and app IDs',()=>{
  const targets=['admin','customer'].flatMap(a=>['android','windows'].map(p=>config(a,p)));
  assert.equal(new Set(targets.map(x=>x.file)).size,4);
  assert.notEqual(targets[0].id,targets[2].id);
  assert.throws(()=>config('rider','android'));
  assert.throws(()=>config('admin','web'));
});
test('APK metadata rejects wrong ID, version, label and non-debug',()=>{
  const c=config('admin','android');
  const good="package: name='"+c.id+"' versionCode='62' versionName='0.6.2'\napplication-label:'"+c.label+"'\napplication-debuggable";
  assert.doesNotThrow(()=>assertApkMetadata(good,c));
  for(const bad of [good.replace(c.id,'other'),good.replace("'62'","'1'"),good.replace('0.6.2','0.1.0'),good.replace(c.label,'other'),good.replace('application-debuggable','')])
    assert.throws(()=>assertApkMetadata(bad,c));
});
test('missing runtime is rejected; no bare EXE accepted',()=>{
  const dir=fs.mkdtempSync(path.join(os.tmpdir(),'orient-test-'));
  assert.equal(runtimeEntries(config('admin','windows')).length,4);
  assert.throws(()=>verifyRuntime(dir,config('admin','windows')));
});
test('manifest checks exact paths, source revision, hashes, and nonempty files',()=>{
  const dir=fs.mkdtempSync(path.join(os.tmpdir(),'orient-test-'));
  fs.mkdirSync(path.join(dir,'checksums'));
  for(const a of ['admin','customer'])for(const p of ['android','windows']){
    const c=config(a,p),file=path.join(dir,p,c.file);
    fs.mkdirSync(path.dirname(file),{recursive:true});
    // Plain text fixture only. This test does not generate an installable artifact.
    fs.writeFileSync(file,'synthetic manifest checksum fixture');
    const m=describeArtifact(file,c,revision,'synthetic fixture');
    fs.writeFileSync(path.join(dir,'checksums',a+'-'+p+'.json'),JSON.stringify(m));
  }
  assert.equal(verifyManifest(dir,revision).artifacts.length,4);
  assert.throws(()=>verifyManifest(dir,'b'.repeat(40)));
  fs.appendFileSync(path.join(dir,'android',config('admin','android').file),'altered');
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
