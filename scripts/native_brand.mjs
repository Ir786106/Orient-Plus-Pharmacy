// Original geometric development launcher mark: teal field, white cross, mint corner.
import {deflateSync} from 'node:zlib';
import fs from 'node:fs';
import path from 'node:path';
function crc32(buffer){
  let n=0xffffffff;
  for(const b of buffer){n^=b;for(let i=0;i<8;i++)n=(n>>>1)^((n&1)?0xedb88320:0);}
  return (n^0xffffffff)>>>0;
}
function chunk(name,data){
  const type=Buffer.from(name),content=Buffer.concat([type,data]),out=Buffer.alloc(12+data.length);
  out.writeUInt32BE(data.length,0);content.copy(out,4);out.writeUInt32BE(crc32(content),8+data.length);return out;
}
export function launcherPng(size){
  if(!Number.isInteger(size)||size<16||size>256)throw Error('Invalid icon size');
  const header=Buffer.alloc(13);header.writeUInt32BE(size,0);header.writeUInt32BE(size,4);header[8]=8;header[9]=6;
  const rows=Buffer.alloc(size*(1+size*4));
  for(let y=0;y<size;y++)for(let x=0;x<size;x++){
    const a=(x+.5)/size,b=(y+.5)/size;
    const cross=(a>.39&&a<.61&&b>.2&&b<.8)||(b>.39&&b<.61&&a>.2&&a<.8);
    const accent=a>.73&&b<.27&&a+b<1.02;
    const rgba=cross?[255,255,255,255]:accent?[45,212,191,255]:[11,143,117,255];
    rows.set(rgba,y*(1+size*4)+1+x*4);
  }
  return Buffer.concat([Buffer.from([137,80,78,71,13,10,26,10]),chunk('IHDR',header),chunk('IDAT',deflateSync(rows)),chunk('IEND',Buffer.alloc(0))]);
}
export function launcherIco(){
  const png=launcherPng(256),head=Buffer.alloc(22);
  head.writeUInt16LE(1,2);head.writeUInt16LE(1,4);head.writeUInt16LE(1,10);head.writeUInt16LE(32,12);
  head.writeUInt32LE(png.length,14);head.writeUInt32LE(22,18);return Buffer.concat([head,png]);
}
export function brandNativeRunner(source,platform){
  if(platform==='android'){
    const res=path.join(source,'app','src','main','res');
    for(const [density,size] of Object.entries({mdpi:48,hdpi:72,xhdpi:96,xxhdpi:144,xxxhdpi:192})){
      const dest=path.join(res,'mipmap-'+density,'ic_launcher.png');
      if(!fs.existsSync(dest))throw Error('Launcher template missing: '+dest);
      fs.writeFileSync(dest,launcherPng(size));
    }
    for(const dir of ['drawable','drawable-v21']){
      const target=path.join(res,dir,'launch_background.xml');
      if(fs.existsSync(target))fs.writeFileSync(target,'<?xml version="1.0" encoding="utf-8"?>\n<layer-list xmlns:android="http://schemas.android.com/apk/res/android"><item android:drawable="@android:color/white"/><item><bitmap android:gravity="center" android:src="@mipmap/ic_launcher"/></item></layer-list>\n');
    }
  }else{
    const target=path.join(source,'runner','resources','app_icon.ico');
    if(!fs.existsSync(target))throw Error('Windows launcher template missing');
    fs.writeFileSync(target,launcherIco());
  }
}
