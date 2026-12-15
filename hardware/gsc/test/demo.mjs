// Start two separate processes with a one-use key. Only the loopback pair is contacted.
import {spawn,execFileSync} from 'node:child_process';
import {randomBytes} from 'node:crypto';
import {once} from 'node:events';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
for (const path of ['examples/client.json','examples/node.json']) {
  const cfg=JSON.parse(readFileSync(path));
  assert.equal(cfg.transport,'udp');
  assert.equal(cfg.ip,'127.0.0.1');
}
const env={...process.env,GSC_KEY:randomBytes(32).toString('hex')};
const server=spawn(process.execPath,['host/gsc.mjs','serve','examples/node.json'],{env,stdio:['ignore','pipe','inherit']});
const timeout=setTimeout(()=>server.kill(),5000);
try {
  const data=await Promise.race([once(server.stdout,'data'),once(server,'exit').then(()=>{throw Error('server quit');})]);
  assert.ok(data[0].toString().includes('"ready":true'));
  const client=execFileSync(process.execPath,['host/gsc.mjs','run','examples/locate.gvm','examples/client.json'],
    {env,timeout:4500,encoding:'utf8'});
  process.stdout.write(client);
  const rows=client.trim().split('\n').map(line=>JSON.parse(line));
  assert.equal(rows.filter(x=>x.ack).length,2);
  assert.equal(rows[2].source,'fixture');
} finally {clearTimeout(timeout);server.kill();}
