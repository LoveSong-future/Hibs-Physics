import {setTimeout as sleep} from 'node:timers/promises';
import {locate,requireValue,uint,selectBand} from './protocol.mjs';

const ops=['HALT','SET','ADD','JZ','JNZ','BAND','SCAN','SEND','FIX','PRINT','WAIT','LOCK','SENDR'];
const name=/^[A-Za-z_][A-Za-z0-9_]*$/;
const lines=source=>source.split(/\r?\n/).map(s=>s.trim()).filter(s=>s && !s.startsWith('#'));
const reg=s=>{requireValue(/^r([0-9]|1[0-5])$/.test(s),'register '+s);return +s.slice(1);};
const integer=s=>{requireValue(/^-?\d+$/.test(s) && +s>=-32768 && +s<=32767,'signed 16-bit integer');return +s;};
function literal(s) {
  const v=JSON.parse(s);
  requireValue(typeof v==='string' && Buffer.byteLength(v)>0 && Buffer.byteLength(v)<=20,'1..20 UTF-8 bytes');
  return JSON.stringify(v);
}
export function compile(source) {
  const out=[], stack=[];
  let counter=0;
  for(const s of lines(source)) {
    let m;
    if((m=s.match(/^repeat (\d+) \{$/))) {
      const r=8+stack.filter(t=>t.r).length;
      requireValue(r<16 && +m[1]>=1 && +m[1]<=64,'repeat depth/count');
      const label='loop'+counter++;
      out.push('SET r'+r+' '+m[1],label+':'); stack.push({r,label});
    } else if((m=s.match(/^if (linked|fixed|acked|r[0-7]) \{$/))) {
      const flag=({linked:'r0',fixed:'r4',acked:'r5'})[m[1]]??m[1];
      const label='skip'+counter++;
      out.push('JZ '+flag+' '+label); stack.push({label});
    } else if(s==='}') {
      const t=stack.pop(); requireValue(t,'unmatched }');
      if(t.r) out.push('ADD r'+t.r+' -1','JNZ r'+t.r+' '+t.label);
      else out.push(t.label+':');
    } else if((m=s.match(/^send (.+)$/))) out.push('SEND '+literal(m[1]));
    else if((m=s.match(/^(let|add) (r[67]) (-?\d+)$/)))
      out.push((m[1]==='let'?'SET ':'ADD ')+m[2]+' '+m[3]);
    else if(/^(scan|lock|fix|halt|sendr r[0-7]|band [1-3]|wait \d+|print r[0-7])$/.test(s)) out.push(s.toUpperCase().replace(' R',' r'));
    else throw Error('unknown GSL statement: '+s);
  }
  requireValue(stack.length===0,'unclosed block');
  out.push('HALT');
  return out.join('\n')+'\n';
}
export function assemble(text) {
  const labels=new Map(), commands=[];
  for(const s of lines(text)) {
    if(!s.endsWith(':')) {commands.push(s); continue;}
    const l=s.slice(0,-1);
    requireValue(name.test(l) && !labels.has(l),'duplicate or invalid label '+l);
    labels.set(l,commands.length);
  }
  requireValue(commands.length>0 && commands.length<=256,'program size');
  const code=Buffer.alloc(4+24*commands.length);
  code.write('GVM1');
  commands.forEach((s,i)=>{
    const b=code.subarray(4+i*24,4+(i+1)*24);
    const [op,a,c,...rest]=s.split(/\s+/);
    requireValue(ops.includes(op),'opcode '+op); b[0]=ops.indexOf(op);
    if(op==='SEND') {
      const value=Buffer.from(JSON.parse(literal(s.slice(4).trim())));
      b[1]=value.length; b.set(value,4); return;
    }
    const n=({SET:2,ADD:2,JNZ:2,JZ:2,BAND:1,PRINT:1,WAIT:1,SENDR:1})[op]??0;
    requireValue(!rest.length && [a,c].filter(Boolean).length===n,'operand count '+s);
    if(n===2 || op==='PRINT' || op==='SENDR') b[1]=reg(a);
    if(op==='JZ'||op==='JNZ') {
      requireValue(labels.has(c) && labels.get(c)<commands.length,'branch '+c);
      b.writeUInt16BE(labels.get(c),2);
    } else if(n===2) b.writeInt16BE(integer(c),2);
    else if(op==='BAND'||op==='WAIT') b.writeInt16BE(integer(a),2);
  });
  verify(code);
  return code;
}
function verify(code) {
  const count=(code.length-4)/24;
  requireValue(code.subarray(0,4).equals(Buffer.from('GVM1')) && uint(count,256) && count>0,'bad image');
  for(let pc=0;pc<count;pc++) {
    const b=code.subarray(4+24*pc,28+24*pc),op=ops[b[0]],r=b[1],v=b.readInt16BE(2);
    requireValue(op && (op==='SEND'?r>=1&&r<=20:r<16),'invalid opcode/register');
    if(op==='JZ'||op==='JNZ') requireValue(uint(v,count-1),'branch bounds');
    if(op==='BAND') requireValue(uint(v-1,2),'band bounds');
    if(op==='WAIT') requireValue(uint(v,5000),'wait bounds');
    if(!['SET','ADD','JZ','JNZ','BAND','WAIT'].includes(op)) requireValue(v===0,'reserved immediate');
    if(!['SET','ADD','JZ','JNZ','PRINT','SEND','SENDR'].includes(op)) requireValue(!r,'reserved register');
    requireValue(!b.subarray(op==='SEND'?4+r:4).some(Boolean),'reserved bytes');
  }
}
export async function execute(code,exchange,site,emit=console.log) {
  verify(code);
  const r=new Int32Array(16);
  let pc=0,band=0,sample,acquired=0;
  const clear=()=>{sample=null;band=0;r.fill(0,0,6);};
  for(let budget=256;budget>0;budget--) {
    requireValue(pc*24+4<code.length,'missing HALT');
    const b=code.subarray(4+24*pc,28+24*pc),op=ops[b[0]],a=b[1],v=b.readInt16BE(2);
    pc++;
    switch(op) {
      case 'HALT': return r;
      case 'SET': r[a]=v; break;
      case 'ADD': r[a]+=v; break;
      case 'JZ': if(!r[a]) pc=v; break;
      case 'JNZ': if(r[a]) pc=v; break;
      case 'PRINT': emit({register:a,value:r[a]});break;
      case 'WAIT': await sleep(v);break;
      case 'SCAN': case 'LOCK': case 'BAND':
        clear();
        if(op==='LOCK') {
          const calibrated=selectBand(site?.calibration);
          emit(calibrated);
          band=calibrated.band;
        }
        for(const channel of op==='SCAN'?[1,2,3]:[op==='LOCK'?band:v]) {
          const reply=await exchange(1,channel);
          emit({probe:channel,reply:!!reply});
          if(reply) {
            band=channel; r[0]=1; r[3]=channel; sample=reply.payload; acquired=Date.now();
            break;
          }
        }
        if(!sample) clear();
        break;
      case 'FIX':
        r[4]=r[1]=r[2]=0;
        requireValue(sample && Date.now()-acquired<=5000,'scan before fix');
        {
          const fix=locate(sample,site);
          r[1]=Math.round(fix.x_mm);r[2]=Math.round(fix.y_mm);r[4]=1;emit(fix);
        }
        break;
      case 'SENDR': case 'SEND':
        requireValue(band,'scan before send');
        r[5]=Number(!!(await exchange(2,band,op==='SENDR'?Buffer.from(String(r[a])):b.subarray(4,4+a))));
        if(!r[5]) clear();
        emit({ack:!!r[5]});break;
    }
  }
  throw Error('instruction budget exceeded');
}
