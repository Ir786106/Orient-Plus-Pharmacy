// Build only reviewed synthetic demonstration applications.
import {spawnSync} from 'node:child_process';
import {createHash} from 'node:crypto';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import {brandNativeRunner} from './native_brand.mjs';

import {version, buildNumber, assertRevision} from './native_version.mjs';
export {version,buildNumber};
const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const apps = {
  unified: {name:'orient_plus_app',label:'Orient Plus Pharmacy (Demo)'},
};
export function config(app, platform) {
  if (!Object.hasOwn(apps,app) || !['android','windows'].includes(platform)) throw Error('Unsupported build target');
  const a=apps[app], stem='OrientPlus-Pharmacy';
  return {...a, app, platform, project:path.join(root,'apps','orient_plus_app'),
    id:'pk.orientpluspharmacy.'+a.name,
    file:platform==='android'?stem+'-v'+version+'-debug.apk':stem+'-Windows-v'+version+'.zip'};
}
function run(command,args,cwd=root,capture=false) {
  const r=spawnSync(command,args,{cwd,shell:process.platform==='win32'&&command==='flutter',encoding:'utf8',stdio:capture?['ignore','pipe','pipe']:'inherit'});
  if(r.error||r.status!==0) throw Error(command+' failed: '+(r.error?.message??r.status)+(capture?'\n'+(r.stderr??''):''));
  return r.stdout?.trim()??'';
}
function replace(file, pattern, value) {
  const old=fs.readFileSync(file,'utf8');
  if(!pattern.test(old)) throw Error('Template marker missing: '+file);
  fs.writeFileSync(file,old.replace(pattern,value));
}
function scaffold(c) {
  const target=path.join(c.project,c.platform);
  if(fs.existsSync(target)){console.log('Preserving existing native platform');return;}
  const temp=fs.mkdtempSync(path.join(os.tmpdir(),'orient-native-'));
  // Generate outside the existing app, then copy ONLY the requested native folder.
  // Leave temp scratch on failure for diagnosis; never delete existing project files.
  run('flutter',['create','--no-pub','--platforms='+c.platform,'--org=pk.orientpluspharmacy','--project-name='+c.name,'runner'],temp);
  const source=path.join(temp,'runner',c.platform);
  if(c.platform==='android'){
    const manifest=path.join(source,'app','src','main','AndroidManifest.xml');
    replace(manifest,/android:label="[^"]*"/,'android:label="'+c.label+'"');
    if(!fs.readFileSync(manifest,'utf8').includes('android.permission.INTERNET'))
      replace(manifest,/<application\b/,'<uses-permission android:name="android.permission.INTERNET"/>\n    <application');
  }else{
    replace(path.join(source,'runner','main.cpp'),new RegExp('L"'+c.name+'"'),'L"'+c.label+'"');
  }
  brandNativeRunner(source,c.platform);
  fs.cpSync(source,target,{recursive:true,errorOnExist:true,force:false});
}
export function assertApkMetadata(badging,c){
  const record=badging.split(/\r?\n/).find(x=>x.startsWith('package: '))??'';
  if(!record.includes("name='"+c.id+"'")||!record.includes("versionName='"+version+"'")||
    !record.includes("versionCode='"+buildNumber+"'")||!badging.includes("application-label:'"+c.label+"'")||
    !badging.includes('application-debuggable')) throw Error('APK identity/version/debug metadata mismatch');
}
function androidTools(){
  const sdk=process.env.ANDROID_SDK_ROOT||process.env.ANDROID_HOME;
  if(!sdk)throw Error('Android SDK environment missing');
  const dir=path.join(sdk,'build-tools');
  const bins=fs.readdirSync(dir).filter(x=>/^\d+\.\d+\.\d+$/.test(x)).sort((a,b)=>b.localeCompare(a,undefined,{numeric:true})).map(x=>path.join(dir,x));
  const bin=bins.find(x=>fs.existsSync(path.join(x,'aapt'))&&fs.existsSync(path.join(x,'apksigner')));
  if(!bin)throw Error('Android aapt/apksigner missing');
  return bin;
}
function assertPE(file){
  const fd=fs.openSync(file,'r');
  try{
    const h=Buffer.alloc(64);
    if(fs.readSync(fd,h,0,64,0)!==64||h.toString('ascii',0,2)!=='MZ')throw Error('Not a PE binary');
    const s=Buffer.alloc(4);
    if(fs.readSync(fd,s,0,4,h.readUInt32LE(60))!==4||!s.equals(Buffer.from([80,69,0,0])))throw Error('Invalid PE signature');
  }finally{fs.closeSync(fd);}
}
export function runtimeEntries(c){return [c.name+'.exe','flutter_windows.dll','data/icudtl.dat','data/flutter_assets/AssetManifest.bin'];}
export function verifyRuntime(dir,c){
  for(const rel of runtimeEntries(c)){
    const s=fs.statSync(path.join(dir,rel));
    if(!s.isFile()||s.size===0)throw Error('Missing/empty runtime: '+rel);
  }
  assertPE(path.join(dir,c.name+'.exe'));
  assertPE(path.join(dir,'flutter_windows.dll'));
}
export function describeArtifact(file,c,revision,signing){
  assertRevision(revision);
  const b=fs.readFileSync(file);
  if(!b.length)throw Error('Empty artifact');
  return {application:c.label,version,buildNumber,platform:c.platform,architecture:c.platform==='windows'?'x64':'multi-ABI debug',
    sourceRevision:revision,path:c.platform+'/'+c.file,sizeBytes:b.length,sha256:createHash('sha256').update(b).digest('hex'),
    signing,backendMode:'synthetic demo only',verification:'built and package checked; install/launch not tested',
    buildEnvironment:process.platform+' '+process.arch};
}
function build(c){
  if((c.platform==='windows'&&process.platform!=='win32')||(c.platform==='android'&&process.platform!=='linux'))throw Error('Wrong runner OS');
  const revision=run('git',['rev-parse','HEAD'],root,true);
  if(process.env.GITHUB_ACTIONS==='true'&&revision!==process.env.GITHUB_SHA)throw Error('Source revision mismatch');
  if(run('git',['status','--porcelain'],root,true))throw Error('Build requires clean reviewed checkout');
  scaffold(c);
  run('flutter',['pub','get'],c.project);
  // Informational lint debt is reported but not fatal to demo compilation.
  // Warnings and errors remain fatal; tests are still mandatory.
  run('flutter',['analyze','--no-fatal-infos'],c.project);
  run('flutter',['test'],c.project);
  const dest=path.join(root,'dist',c.platform,c.file);
  fs.mkdirSync(path.dirname(dest),{recursive:true});
  if(fs.existsSync(dest))throw Error('Artifact already exists; use fresh checkout');
  let signing;
  if(c.platform==='android'){
    run('flutter',['build','apk','--debug','--target=lib/main.dart','--build-name='+version,'--build-number='+buildNumber],c.project);
    const apk=path.join(c.project,'build','app','outputs','flutter-apk','app-debug.apk'),bin=androidTools();
    assertApkMetadata(run(path.join(bin,'aapt'),['dump','badging',apk],root,true),c);
    run(path.join(bin,'apksigner'),['verify','--verbose',apk]);
    fs.copyFileSync(apk,dest,fs.constants.COPYFILE_EXCL);
    signing='Debug/test signed APK, not production';
  }else{
    run('flutter',['build','windows','--release','--target=lib/main.dart','--build-name='+version,'--build-number='+buildNumber],c.project);
    const source=path.join(c.project,'build','windows','x64','runner','Release');
    verifyRuntime(source,c);
    // Flutter's Windows resource version uses major.minor.patch.build.
    const exe=path.join(source,c.name+'.exe');
    const numeric=run('powershell.exe',['-NoProfile','-NonInteractive','-Command',
      "(Get-Item -LiteralPath '"+exe.replaceAll("'","''")+"').VersionInfo | ForEach-Object { '{0}.{1}.{2}.{3}' -f $_.FileMajorPart,$_.FileMinorPart,$_.FileBuildPart,$_.FilePrivatePart }"],root,true);
    if(numeric!==version+'.'+buildNumber)throw Error('Windows file version mismatch: '+numeric);
    const folder=c.file.replace('-Windows-','-').replace(/\.zip$/,''),staged=path.join(root,'dist','windows',folder);
    if(fs.existsSync(staged))throw Error('Staging folder already exists');
    fs.cpSync(source,staged,{recursive:true,errorOnExist:true,force:false});
    verifyRuntime(staged,c);
    run('tar.exe',['-a','-c','-f',dest,'-C',path.dirname(staged),folder]);
    const list=run('tar.exe',['-tf',dest],root,true).replaceAll('\\','/').split(/\r?\n/);
    for(const entry of runtimeEntries(c))if(!list.includes(folder+'/'+entry))throw Error('Archive missing '+entry);
    signing='Unsigned Windows development package';
  }
  const manifest=describeArtifact(dest,c,revision,signing),check=path.join(root,'dist','checksums');
  fs.mkdirSync(check,{recursive:true});
  const name=c.app+'-'+c.platform;
  fs.writeFileSync(path.join(check,name+'.json'),JSON.stringify(manifest,null,2)+'\n',{flag:'wx'});
  fs.writeFileSync(path.join(check,name+'.sha256'),manifest.sha256+'  '+c.file+'\n',{flag:'wx'});
  console.log('Verified artifact: '+dest+' ('+manifest.sizeBytes+' bytes)');
}
if(process.argv[1]&&path.resolve(process.argv[1])===fileURLToPath(import.meta.url))build(config(...process.argv.slice(2)));
