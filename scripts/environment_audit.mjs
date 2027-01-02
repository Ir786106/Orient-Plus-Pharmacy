// Read-only, bounded Windows readiness diagnostics. Never output raw command stdout/stderr.
import {spawnSync} from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
export function classify(result,successPattern){
  if(result.error?.code==='ETIMEDOUT')return 'timeout';
  if(result.error?.code==='ENOENT')return 'not-found';
  const output=(String(result.stdout??'')+'\n'+String(result.stderr??'')).replace(/\0/g,'');
  if(/access is denied|permission denied|\bEACCES\b|\bEPERM\b|forbidden by its access permissions|cannot be accessed/i.test(output)||result.error?.code==='EACCES'||result.error?.code==='EPERM')return 'permission-blocked';
  if(/failed to connect to the docker API|cannot connect to the docker daemon|daemon unavailable|pipe\/docker_engine/i.test(output))return 'engine-unavailable';
  if(/invalid command line option|unknown option|unknown flag/i.test(output))return 'unsupported-option';
  if(result.status!==0||result.error)return 'failed';
  if(successPattern&&!successPattern.test(output))return 'unverified';
  return 'verified';
}
export function localReady(results){return ['wslRuntime','dockerEngine','supabaseCli','localTarget'].every(key=>results[key]==='verified');}
function run(exe,args,pattern,options={}){
  const r=spawnSync(exe,args,{cwd:root,encoding:'utf8',timeout:options.timeout??8000,windowsHide:true,shell:false,env:process.env,maxBuffer:1024*1024});
  return classify(r,pattern);
}
function file(p){try{return fs.statSync(p).isFile();}catch{return false;}}
function first(...paths){return paths.filter(Boolean).find(file);}
function checkTarget(){
  try{
    const s=fs.readFileSync(path.join(root,'supabase/config.toml'),'utf8');
    if(process.env.DOCKER_HOST||process.env.DOCKER_CONTEXT||fs.existsSync(path.join(root,'supabase/.temp/project-ref')))return 'unsafe-target';
    if(!/^project_id\s*=\s*"orient-plus-pharmacy-local"\s*$/m.test(s)||!/^port\s*=\s*54321\s*$/m.test(s)||!/^port\s*=\s*54322\s*$/m.test(s))return 'unsafe-target';
    return 'verified';
  }catch{return 'unverified';}
}
function winCmd(exe,args,pattern){return run(process.env.ComSpec||'cmd.exe',['/d','/s','/c',exe,...args],pattern);}
function audit(){
  const win=process.platform==='win32';
  if(!win)throw Error('This diagnostic is for the authorized Windows development environment.');
  const flutterRoot=process.env.FLUTTER_ROOT||'C:/flutter/sdk/flutter';
  const dart=first(path.join(flutterRoot,'bin/cache/dart-sdk/bin/dart.exe'));
  const supabase=first(path.join(root,'node_modules/.bin/supabase.cmd'));
  const flutterfire=first(process.env.LOCALAPPDATA&&path.join(process.env.LOCALAPPDATA,'Pub/Cache/bin/flutterfire.bat'));
  let cache='not-found';
  try{const f=fs.openSync(path.join(flutterRoot,'bin/cache/lockfile'),'r+');fs.closeSync(f);cache='verified';}catch(e){cache=['EACCES','EPERM'].includes(e.code)?'permission-blocked':e.code==='ENOENT'?'not-found':'failed';}
  const results={node:run(process.execPath,['--version'],/v\d+\./),npm:winCmd('npm.cmd',['--version'],/\d+\.\d+/),dart:dart?run(dart,['--version'],/Dart SDK version/):'not-found',flutterCache:cache,
    wslStatus:run('wsl.exe',['--status']),wslVersion:run('wsl.exe',['--version']),wslRuntime:'unverified',
    dockerCli:run('docker.exe',['--version'],/Docker version/),dockerEngine:run('docker.exe',['version','--format','{{.Server.Version}}'],/\d+\.\d+\.\d+/),
    supabaseCli:supabase?winCmd('node_modules\\.bin\\supabase.cmd',['--version'],/\d+\.\d+\.\d+/):run('supabase.exe',['--version'],/\d+\.\d+\.\d+/),
    firebaseCli:winCmd('firebase.cmd',['--version'],/\d+\.\d+\.\d+/),flutterfireFile:flutterfire?'present-not-runtime-verified':'not-found',
    python:run('python.exe',['--version'],/Python \d+\./),java:run('java.exe',['-version'],/version "\d+/),
    localTarget:checkTarget()};
  // Only run default Linux executable after status succeeds. No distro mutation.
  if(results.wslStatus==='verified')results.wslRuntime=run('wsl.exe',['--exec','true']);
  return {platform:process.platform,localBackendPrerequisites:localReady(results),checks:results,note:'Read-only checks; no install, login, deployment, reset, container, or service start performed.'};
}
if(process.argv[1]&&path.resolve(process.argv[1])===fileURLToPath(import.meta.url)){
  try{const result=audit();console.log(JSON.stringify(result,null,2));if(!result.localBackendPrerequisites)process.exitCode=1;}catch{console.error('Windows readiness audit failed without exposing command output.');process.exitCode=1;}
}
