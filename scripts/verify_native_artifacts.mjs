import fs from 'node:fs';
import path from 'node:path';
import {createHash} from 'node:crypto';
import {config,version,buildNumber} from './native_build.mjs';

export function verifyManifest(dist, revision) {
  if (!/^[0-9a-f]{40,64}$/.test(revision??'')) throw Error('Missing event revision');
  const entries=[];
  for(const app of ['admin','customer']) for(const platform of ['android','windows']){
    const c=config(app,platform);
    const m=JSON.parse(fs.readFileSync(path.join(dist,'checksums',app+'-'+platform+'.json'),'utf8'));
    if(m.sourceRevision!==revision || m.version!==version || m.buildNumber!==buildNumber ||
       m.path!==platform+'/'+c.file || m.application!==c.label || m.platform!==platform ||
       m.backendMode!=='synthetic demo only') throw Error('Artifact manifest mismatch: '+app+' '+platform);
    const b=fs.readFileSync(path.join(dist,platform,c.file));
    if(!b.length || b.length!==m.sizeBytes || createHash('sha256').update(b).digest('hex')!==m.sha256)
      throw Error('Artifact checksum mismatch: '+c.file);
    entries.push(m);
  }
  return {version,sourceRevision:revision,verification:'four native package checks and artifact checksum readback; no device launch',artifacts:entries};
}
if(process.argv[1]?.endsWith('verify_native_artifacts.mjs')){
  fs.writeFileSync('dist/BUILD_MANIFEST.json',JSON.stringify(verifyManifest('dist',process.env.GITHUB_SHA),null,2)+'\n',{flag:'wx'});
}
