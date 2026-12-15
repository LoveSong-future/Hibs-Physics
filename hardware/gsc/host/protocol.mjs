import { createHmac, randomBytes, timingSafeEqual } from 'node:crypto';

export const tones = [[8000,12000],[16000,20000],[24000,28000]];
export const now = () => Math.floor(Date.now()/1000);
export function requireValue(ok, reason) {
  if (!ok) throw new Error(reason);
}
export const uint = (x,max) => Number.isInteger(x) && x >= 0 && x <= max;
export const address = x => uint(x,65535) && x !== 0;
export function crc(bytes) {
  let c=0xffff;
  for(const b of bytes) {
    c ^= b<<8;
    for(let i=0;i<8;i++) c=((c<<1)^((c&0x8000)?0x1021:0))&65535;
  }
  return c;
}
const mac=(b,key)=>createHmac('sha256',key).update(b.subarray(0,44)).digest().subarray(0,16);
function header(kind,band,src,dst,size) {
  requireValue([1,2,129,130].includes(kind) && uint(band-1,2) &&
    address(src) && address(dst) && src!==dst && uint(size,20),'invalid header');
  requireValue(({1:0,129:20,130:0})[kind]===size || (kind===2 && size>0),'invalid payload size');
}
export function encode({kind,band,src,dst,nonce=randomBytes(8),stamp=now(),payload=Buffer.alloc(0)},key) {
  header(kind,band,src,dst,payload.length);
  requireValue(nonce.length===8 && key.length===32,'key/nonce size');
  const b=Buffer.alloc(64);
  b.writeUInt32BE(0xaa55d391); b.set([1,kind,band,payload.length],4);
  b.writeUInt16BE(src,8); b.writeUInt16BE(dst,10); b.set(nonce,12);
  b.writeUInt32BE(stamp,20); b.set(payload,24); b.set(mac(b,key),44);
  b.writeUInt16BE(crc(b.subarray(0,60)),60); b.writeUInt16BE(0x55aa,62);
  return b;
}
export function decode(b,key) {
  requireValue(key.length===32 && b.length===64 && b.readUInt32BE()===0xaa55d391 &&
    b[4]===1 && b.readUInt16BE(62)===0x55aa,'frame sync');
  requireValue(crc(b.subarray(0,60))===b.readUInt16BE(60),'CRC');
  requireValue(timingSafeEqual(mac(b,key),b.subarray(44,60)),'authentication');
  const kind=b[5], band=b[6], size=b[7], src=b.readUInt16BE(8), dst=b.readUInt16BE(10);
  header(kind,band,src,dst,size);
  requireValue(!b.subarray(24+size,44).some(Boolean),'padding');
  return {kind,band,src,dst,nonce:b.subarray(12,20),stamp:b.readUInt32BE(20),payload:b.subarray(24,24+size)};
}
export function telemetry(sample) {
  const b=Buffer.alloc(20);
  if (!sample) return b;
  requireValue(address(sample.map) && ['fixture','external'].includes(sample.source) &&
    Array.isArray(sample.mm) && sample.mm.length===4 && sample.mm.every(d=>uint(d,10000000)),'invalid ranges');
  if(sample.source==='external')
    requireValue(uint(now()-sample.stamp,5),'stale external ranges');
  b[0]=sample.source==='fixture'?1:2; b.writeUInt16BE(sample.map,2);
  sample.mm.forEach((d,i)=>b.writeUInt32BE(d,4+4*i));
  return b;
}
// Subtract squared circular range equations. Solve the three remaining rows
// in least squares, then gate the solution with original (unsquared) residuals.
export function locate(payload,site) {
  requireValue(payload.length===20 && [1,2].includes(payload[0]) && payload[1]===0 &&
    payload.readUInt16BE(2)===site.map && address(site.map),'missing ranges or map mismatch');
  const a=site.anchors;
  requireValue(Array.isArray(a) && a.length===4 && a.every(p=>Array.isArray(p) && p.length===2 &&
    p.every(v=>Number.isSafeInteger(v) && Math.abs(v)<=1e7)) && new Set(a.map(String)).size===4 &&
    Number.isFinite(site.limit) && site.limit>0,'invalid anchor map');
  const r=a.map((_,i)=>payload.readUInt32BE(4+4*i));
  requireValue(r.every(v=>v<=1e7),'range limit');
  const [x0,y0]=a[0];
  let xx=0,xy=0,yy=0,xz=0,yz=0;
  for(let i=1;i<4;i++) {
    const x=a[i][0]-x0,y=a[i][1]-y0;
    const z=(x*x+y*y+r[0]**2-r[i]**2)/2;
    xx+=x*x; xy+=x*y; yy+=y*y; xz+=x*z; yz+=y*z;
  }
  const det=xx*yy-xy*xy;
  requireValue(det>1e-5*(xx+yy)**2,'degenerate anchor geometry');
  const x=x0+(xz*yy-yz*xy)/det, y=y0+(yz*xx-xz*xy)/det;
  const worst=Math.max(...a.map(([u,v],i)=>Math.abs(Math.hypot(x-u,y-v)-r[i])));
  requireValue(worst<=site.limit,'range residual exceeds limit');
  return {source:payload[0]===1?'fixture':'external',x_mm:x,y_mm:y,max_error_mm:worst};
}

// The fitted scale is a laboratory input. No default conversion from SI tesla.
export function selectBand({curlAbs,hzPerUnit,toleranceHz}={}) {
  requireValue([curlAbs,hzPerUnit,toleranceHz].every(Number.isFinite) &&
    curlAbs>0 && hzPerUnit>0 && toleranceHz>=0 && toleranceHz<=1000,'calibration required');
  const targetHz=curlAbs/2*hzPerUnit;
  const band=tones.findIndex(([low])=>Math.abs(low-targetHz)<=toleranceHz)+1;
  requireValue(band!==0,'outside measured passband');
  return {band,targetHz};
}

// An HF2 snapshot is a separate instrument record. Never mix it into an ACK.
export function readHF2(hex) {
  requireValue(typeof hex==='string' && /^[0-9a-fA-F]{32}$/.test(hex),'HF2 snapshot length');
  const bits=BigInt('0x'+hex), status=Number(bits>>120n);
  requireValue((status&0xd7)===0xd0 && (bits&63n)===0n,'HF2 observation unavailable');
  const diff=Number(BigInt.asIntN(25,bits>>30n));
  const off=Number((bits>>6n)&0xffffffn);
  const candidate=!!(status&8);
  requireValue(off>0 && off+diff>0 && off+diff<=0xffffff && (!candidate || diff>0),'HF2 counters');
  return {tag:parseInt(hex.slice(2,4),16),rci:diff/off,candidate};
}
