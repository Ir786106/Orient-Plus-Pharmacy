import {test} from 'node:test';
import assert from 'node:assert/strict';
import {validateConfig,dartOptions} from './firebase_registration.mjs';
const project='orient-plus-pharmacy',sender='1001206271923',bucket=project+'.firebasestorage.app';
const key='AIza'+'A'.repeat(35);
function fixture(){
  const android={project_info:{project_id:project,project_number:sender,storage_bucket:bucket},client:[{client_info:{mobilesdk_app_id:'1:'+sender+':android:e229d50c208ace1a2685c6',android_client_info:{package_name:'pk.orientpluspharmacy.orient_plus_app'}},api_key:[{current_key:key}]}]};
  const plist=Object.entries({PROJECT_ID:project,GCM_SENDER_ID:sender,STORAGE_BUCKET:bucket,BUNDLE_ID:'pk.orientpluspharmacy.orientplusapp',GOOGLE_APP_ID:'1:'+sender+':ios:bdc54f3e3e9805b92685c6',API_KEY:key}).map(([k,v])=>'<key>'+k+'</key><string>'+v+'</string>').join('');
  const web={projectId:project,messagingSenderId:sender,storageBucket:bucket,appId:'1:'+sender+':web:19707c153ba368222685c6',authDomain:project+'.firebaseapp.com',measurementId:'G-TEST',apiKey:key};
  return [android,plist,web];
}
test('matching registrations generate options but no Windows fallback',()=>{const o=validateConfig(...fixture());assert.deepEqual(Object.keys(o),['android','ios','web']);assert.match(dartOptions(o),/UnsupportedError/);});
test('wrong project rejected',()=>{const f=fixture();f[2].projectId='other';assert.throws(()=>validateConfig(...f),/project/);});
test('wrong Android package rejected',()=>{const f=fixture();f[0].client[0].client_info.android_client_info.package_name='other';assert.throws(()=>validateConfig(...f),/package/);});
test('wrong Apple bundle rejected',()=>{const f=fixture();f[1]=f[1].replace('pk.orientpluspharmacy.orientplusapp','other');assert.throws(()=>validateConfig(...f),/bundle/);});
test('wrong web application rejected',()=>{const f=fixture();f[2].appId='other';assert.throws(()=>validateConfig(...f),/Web app/);});
test('invalid key rejected',()=>{const f=fixture();f[2].apiKey='private-key';assert.throws(()=>validateConfig(...f),/client key/);});
test('duplicate Android registration rejected',()=>{const f=fixture();f[0].client.push(f[0].client[0]);assert.throws(()=>validateConfig(...f),/package/);});
test('duplicate Apple key rejected',()=>{const f=fixture();f[1]+='<key>PROJECT_ID</key><string>other</string>';assert.throws(()=>validateConfig(...f),/duplicate/);});
