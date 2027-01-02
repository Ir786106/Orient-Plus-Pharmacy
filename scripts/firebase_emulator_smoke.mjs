// Synthetic demo-only emulator test. No production SDK, no secrets in logs.
import {randomUUID} from 'node:crypto';
const host=process.env.FIREBASE_AUTH_EMULATOR_HOST;
if(host!=='127.0.0.1:9099') throw Error('Expected loopback Firebase Auth emulator');
const email=randomUUID()+'@example.invalid',password=randomUUID();
async function call(method,payload){
  const r=await fetch('http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:'+method+'?key=demo-key',{method:'POST',redirect:'error',headers:{'content-type':'application/json'},body:JSON.stringify(payload),signal:AbortSignal.timeout(10000)});
  if(!r.ok)throw Error('Demo Auth operation failed: '+r.status);
  return r.json();
}
const a=await call('signUp',{email,password,returnSecureToken:true});
const b=await call('signInWithPassword',{email,password,returnSecureToken:true});
if(!a.localId||a.localId!==b.localId||!b.idToken)throw Error('Demo Auth identity mismatch');
console.log('PASS: synthetic Firebase Auth emulator signup and login');

