import {readFileSync,writeFileSync} from 'node:fs';
import {compile,assemble,execute} from './language.mjs';
import {client,serve} from './link.mjs';
import {readHF2} from './protocol.mjs';

const [action,file,out]=process.argv.slice(2);
const read=p=>readFileSync(p,'utf8');
const config=p=>JSON.parse(read(p));
const log=obj=>console.log(JSON.stringify(obj));
try {
  switch(action) {
    case 'hf2': log(readHF2(file)); break;
    case 'compile': writeFileSync(out,compile(read(file))); break;
    case 'asm': writeFileSync(out,assemble(read(file))); break;
    case 'serve': await serve(config(file),p=>log({message:p.toString()}),()=>log({ready:true})); break;
    case 'run': {
      const c=config(out);
      const code=file.endsWith('.gsl')?assemble(compile(read(file))):
        file.endsWith('.gsa')?assemble(read(file)):readFileSync(file);
      await execute(code,client(c),c.site,log);
      break;
    }
    default: throw Error('hf2 32-digit-hex | compile src.gsl out.gsa | asm src.gsa out.gvm | serve node.json | run program client.json');
  }
} catch(e) {console.error(e.message);process.exitCode=1;}
