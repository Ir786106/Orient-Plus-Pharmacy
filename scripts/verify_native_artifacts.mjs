import fs from 'node:fs';
import path from 'node:path';
import {createHash} from 'node:crypto';
import {isDeepStrictEqual} from 'node:util';
import {fileURLToPath} from 'node:url';
import {config,version,buildNumber} from './native_build.mjs';
import {assertRevision} from './native_version.mjs';

export function verifyManifest(dist, revision) {
  assertRevision(revision);
  const entries=[];
  for(const platform of ['android','windows']){
    const app='unified', c=config(app,platform);
    const m=JSON.parse(fs.readFileSync(path.join(dist,'checksums',app+'-'+platform+'.json'),'utf8'));
    if(m.sourceRevision!==revision || m.version!==version || m.buildNumber!==buildNumber ||
       m.path!==platform+'/'+c.file || m.application!==c.label || m.platform!==platform ||
       m.backendMode!=='synthetic demo only') throw Error('Artifact manifest mismatch: '+app+' '+platform);
    const b=fs.readFileSync(path.join(dist,platform,c.file));
    const sum=createHash('sha256').update(b).digest('hex');
    if(!b.length || b.length!==m.sizeBytes || sum!==m.sha256)
      throw Error('Artifact checksum mismatch: '+c.file);
    if(fs.readFileSync(path.join(dist,'checksums',app+'-'+platform+'.sha256'),'utf8')!==sum+'  '+c.file+'\n')
      throw Error('Per-platform checksum record mismatch');
    entries.push(m);
  }
  return {version,buildNumber,sourceRevision:revision,verification:'two unified native package checks and artifact checksum readback; no device launch',artifacts:entries};
}
export function checksumText(manifest) {
  return manifest.artifacts.map(m=>m.sha256+'  '+path.basename(m.path)).join('\n')+'\n';
}
export function verifyBundle(dist, revision) {
  const expected=verifyManifest(dist,revision);
  const actual=JSON.parse(fs.readFileSync(path.join(dist,'BUILD_MANIFEST.json'),'utf8'));
  if(!isDeepStrictEqual(actual,expected))throw Error('Combined manifest mismatch');
  if(fs.readFileSync(path.join(dist,'SHA256SUMS.txt'),'utf8')!==checksumText(expected))
    throw Error('Combined checksum mismatch');
  return expected;
}
if(process.argv[1] && path.resolve(process.argv[1])===fileURLToPath(import.meta.url)){
  const manifest=verifyManifest('dist',process.env.GITHUB_SHA);
  fs.writeFileSync('dist/BUILD_MANIFEST.json',JSON.stringify(manifest,null,2)+'\n',{flag:'wx'});
  fs.writeFileSync('dist/SHA256SUMS.txt',checksumText(manifest),{flag:'wx'});
}
