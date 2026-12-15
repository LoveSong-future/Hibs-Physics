import {createSocket} from 'node:dgram';
import {isIPv4} from 'node:net';
import {readFileSync} from 'node:fs';
import {execFileSync} from 'node:child_process';
import {fileURLToPath} from 'node:url';
import {setTimeout as sleep} from 'node:timers/promises';
import {encode,decode,now,requireValue,uint,address,telemetry} from './protocol.mjs';

export function check(c) {
  requireValue(address(c.local) && address(c.peer) && c.local!==c.peer,'pair addresses');
  requireValue(['udp','spi'].includes(c.transport) && uint(c.band-1,2),'transport/band');
  if(c.transport==='udp') requireValue(isIPv4(c.ip) && uint(c.port-1,65534),'IPv4 endpoint');
  else requireValue(/^\/dev\/spidev\d+\.\d+$/.test(c.device),'invalid SPI device');
  requireValue(/^[0-9a-fA-F]{64}$/.test(process.env.GSC_KEY??''),'set GSC_KEY to 32 random bytes in hex');
  return Buffer.from(process.env.GSC_KEY,'hex');
}
export function responder(c,key,onData) {
  const recent=new Map();
  return raw=>{
    const f=decode(raw,key), t=now();
    requireValue(f.src===c.peer && f.dst===c.local && f.band===c.band &&
      f.kind<128 && Math.abs(t-f.stamp)<=15,'outside pairing, band or time window');
    for(const [n,v] of recent) if(v.expires<t) recent.delete(n);
    const n=f.nonce.toString('hex'), old=recent.get(n);
    if(old) {
      requireValue(old.raw.equals(raw),'nonce collision');
      return old.reply;
    }
    requireValue(recent.size<256,'pair busy');
    let payload;
    if(f.kind===1) {
      let sample=c.sample;
      if(c.rangeFile) {
        sample=JSON.parse(readFileSync(c.rangeFile,'utf8'));
        requireValue(sample.source==='external','external file required');
      }
      payload=telemetry(sample);
    }
    const reply=encode({kind:f.kind+128,band:c.band,src:c.local,dst:c.peer,nonce:f.nonce,payload},key);
    recent.set(n,{expires:f.stamp+15,raw,reply});
    if(f.kind===2) onData(f.payload);
    return reply;
  };
}
function transfer(c,command,frame=Buffer.alloc(64)) {
  const path=fileURLToPath(new URL('./spi.py',import.meta.url));
  const result=execFileSync('python3',[path,c.device,Buffer.concat([Buffer.from([command]),frame]).toString('hex')],
    {timeout:2000,encoding:'buffer'});
  requireValue(result.length===65,'SPI transaction failed');
  return result;
}
async function tune(c,band) {
  // Drain an old frame before retuning. Never transmit into an active receiver.
  transfer(c,0x30);
  const s=transfer(c,0x20+band)[0];
  requireValue(!(s&0xe0),'modem busy');
}
async function transmit(c,band,frame) {
  const s=transfer(c,0x10+band,frame)[0];
  requireValue(!(s&0xe0),'modem busy');
}
async function receive(c,deadline,accept) {
  while(Date.now()<deadline) {
    const r=transfer(c,0x30);
    if((r[0]&32) && accept(r.subarray(1))) return true;
    await sleep(20);
  }
  return false;
}
export async function serve(c,onData,ready) {
  const answer=responder(c,check(c),onData);
  if(c.transport==='spi') {
    await tune(c,c.band); ready();
    for(;;) await receive(c,Date.now()+3000,raw=>{
      let reply;
      try {reply=answer(raw);} catch {return false;}
      transfer(c,0x10+c.band,reply);
      return true;
    });
  }
  const sock=createSocket('udp4');
  sock.on('message',(raw,from)=>{
    let reply;
    try {reply=answer(raw);} catch {return;}
    sock.send(reply,from.port,from.address);
  });
  sock.bind(c.port,c.ip,()=>ready(sock));
  return sock;
}
export function client(c) {
  const key=check(c);
  return async (kind,band,payload)=>{
    const raw=encode({kind,band,src:c.local,dst:c.peer,payload},key);
    let reply;
    function accept(buf) {
      try {
        const f=decode(buf,key);
        if(f.src!==c.peer || f.dst!==c.local || f.band!==band || f.kind!==kind+128 ||
          Math.abs(f.stamp-now())>15 || !f.nonce.equals(raw.subarray(12,20))) return false;
        reply=f; return true;
      } catch {return false;}
    }
    if(c.transport==='spi') {
      await tune(c,band);
      await transmit(c,band,raw);
      await receive(c,Date.now()+3000,accept);
    } else {
      const socket=createSocket('udp4');
      try {
        await new Promise((done,fail)=>{
          const timer=setTimeout(done,450);
          socket.once('error',e=>{clearTimeout(timer); fail(e);});
          socket.on('message',(b,r)=>{
            if(r.address===c.ip && r.port===c.port && accept(b)) {clearTimeout(timer); done();}
          });
          socket.send(raw,c.port,c.ip);
        });
      } finally {socket.close();}
    }
    return reply;
  };
}
