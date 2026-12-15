import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync,writeFileSync} from 'node:fs';
import {randomBytes} from 'node:crypto';
import {crc,encode,decode,telemetry,locate,now} from '../host/protocol.mjs';
import {assemble,compile,execute} from '../host/language.mjs';
import {client,serve,responder} from '../host/link.mjs';

const read=p=>readFileSync('examples/'+p);
const remote=JSON.parse(read('node.json')), local=JSON.parse(read('client.json'));
const key=Buffer.alloc(32,0x5a);
const request={src:7,dst:42,kind:1,band:2};
const code=assemble(compile(read('locate.gsl').toString()));
test('CRC-16 check, authenticated frame, all 512 bit flips and wrong key',()=>{
  assert.equal(crc(Buffer.from('123456789')),0x29b1);
  const raw=encode(request,key);
  assert.equal(decode(raw,key).src,7);
  assert.throws(()=>decode(raw,Buffer.alloc(32)),/authentication/);
  for(let k=0;k<512;k++) {
    const b=Buffer.from(raw); b[k>>3]^=1<<(k%8);
    assert.throws(()=>decode(b,key));
  }
  const vectors=[1,2,3].map(band=>encode({...request,kind:2,band,nonce:Buffer.alloc(8,band),
    stamp:123456789,payload:Buffer.from('GSC '+band)},key).toString('hex'));
  writeFileSync('build/vectors.hex',vectors.join('\n')+'\n');
});
test('nonce cache, address, band, expiry, stale telemetry',()=>{
  const seen=[],answer=responder(remote,key,p=>seen.push(p));
  const raw=encode({...request,kind:2,payload:Buffer.from('HELLO')},key);
  assert.deepEqual(answer(raw),answer(raw));
  assert.equal(seen.length,1);
  for(const change of [{src:8},{dst:43},{band:1},{stamp:now()-16},{stamp:now()+16}])
    assert.throws(()=>answer(encode({...request,...change},key)));
  assert.throws(()=>answer(encode({...request,nonce:raw.subarray(12,20)},key)),/collision/);
  assert.throws(()=>telemetry({...remote.sample,source:'external',stamp:now()-10}));
});
test('independent ranges, inconsistent map, residual and rank rejection',()=>{
  const t=telemetry(remote.sample), site=local.site;
  const p=locate(t,site);
  assert.ok(Math.abs(p.x_mm-2000)<1 && Math.abs(p.y_mm-3000)<1);
  assert.throws(()=>locate(t,{...site,map:111}));
  assert.throws(()=>locate(t,{...site,anchors:[[0,0],[1,0],[2,0],[3,0]]}),/degenerate/);
  assert.throws(()=>locate(telemetry(),site));
  t.writeUInt32BE(100,4);
  assert.throws(()=>locate(t,site),/residual/);
});
test('GSL compiler, assembler, bad inputs and VM bounds',async()=>{
  assert.deepEqual(code,read('locate.gvm'));
  assert.deepEqual(assemble(read('locate.gsa').toString()),code);
  for(const s of ['if linked {','send "123456789012345678901"','repeat 0 {','exec "x"'])
    assert.throws(()=>compile(s));
  for(const s of ['JZ r0 fail','SET r16 0','BAND 4','WAIT -1','x:\nx:\nHALT'])
    assert.throws(()=>assemble(s));
  await assert.rejects(execute(assemble('x:\nJZ r0 x'),null,null),/budget/);
  await assert.rejects(execute(assemble('FIX\nHALT'),null,null),/scan before/);
  const bad=Buffer.from(code);bad[4]=250;
  await assert.rejects(execute(bad,null,null),/opcode/);
  const out=await execute(code,async()=>undefined,local.site,()=>{});
  assert.equal(out[0]+out[6],0);
});
test('paired UDP scan, fix and delivery over real loopback sockets',async()=>{
  process.env.GSC_KEY=randomBytes(32).toString('hex');
  const messages=[],events=[];
  const sock=await new Promise((resolve,reject)=>serve(remote,v=>messages.push(v.toString()),resolve)
    .then(s=>s.once('error',reject),reject));
  try {
    const r=await execute(code,client(local),local.site,e=>events.push(e));
    assert.equal(r[3],2);assert.equal(r[6],2);assert.equal(r[4],1);
    assert.deepEqual(messages,['GSC ready','GSC ready']);
    assert.equal(events[2].source,'fixture');
    console.log(JSON.stringify(events));
  } finally {sock.close();}
});
test('normalised calibration, register send and independent HF2 readout',async()=>{
  const {selectBand,readHF2}=await import('../host/protocol.mjs');
  const calibration={curlAbs:32,hzPerUnit:1000,toleranceHz:50};
  assert.equal(selectBand(calibration).band,2);
  assert.throws(()=>selectBand({...calibration,curlAbs:0}));
  assert.throws(()=>selectBand({...calibration,curlAbs:28}));
  const sent=[];
  await execute(assemble(compile('lock\nlet r6 17\nadd r6 -2\nsendr r6')),async(type,band,body)=>{
    assert.equal(band,2);
    if(type===2) sent.push(body.toString());
    return {payload:Buffer.alloc(20)};
  },{calibration},()=>{});
  assert.deepEqual(sent,['15']);
  const snapshot=((0xf8n<<120n)+(0x71n<<112n)+(31n<<30n)+(100000n<<6n)).toString(16);
  assert.deepEqual(readHF2(snapshot),{tag:113,rci:0.00031,candidate:true});
  assert.throws(()=>readHF2('e0718000806000500000000000000000'));
});
