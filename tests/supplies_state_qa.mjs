import assert from "node:assert/strict";
import {seed, boot, advance, ledger, world} from "../hosting/cloudflare/state.mjs";
const id="a".repeat(64), other="b".repeat(64);
const hero={name:"Aster",people:4,style:1,commissions:3};
const friend={name:"Briar",people:2,style:0,commissions:1};
let current=boot(seed([id,other]),"fixture");
current=advance(current,"fixture",{seq:1,file:"",data:""});
current=advance(current,"fixture",{seq:2,file:ledger,data:JSON.stringify({version:10,profiles:{[id]:hero,[other]:friend}})});
const original=current;
const now={version:11,profiles:{[id]:{...hero,supplies:[2,1,0]},[other]:{...friend,supplies:[0,0,0]}}};
const write=(state,body)=>advance(state,"fixture",{seq:state.seq+1,file:ledger,data:JSON.stringify(body)});
for(const invalid of [[100,0,0],[0,0,21],[1.5,0,0],[true,0,0],[],null]){
  assert.throws(()=>write(current,{...now,profiles:{...now.profiles,[id]:{...hero,supplies:invalid}}}));
}
current=write(current,now);
assert.deepEqual(JSON.parse(current.files[ledger]),now);
assert.equal(current.files[world],original.files[world]);
assert.equal(current.files[world+"."+id+".fog"],original.files[world+"."+id+".fog"]);
const afterDelete=write(current,{...now,profiles:{[id]:now.profiles[id]}});
assert(!Object.hasOwn(afterDelete.files,world+"."+other+".fog"));
assert.equal(afterDelete.files[world+"."+id+".fog"],current.files[world+"."+id+".fog"]);
assert.throws(()=>write(current,JSON.parse(original.files[ledger])));
assert.throws(()=>write(current,{...now,profiles:{...now.profiles,[id]:{...now.profiles[id],name:"Replaced"}}}));
assert.deepEqual(JSON.parse(boot(current,"new").files[ledger]),now);
console.log("PASS: hosted checkpoint preserves identities and maps across v10 -> v11 and boot; bounded stocks, one-character deletion, identity overwrite and schema downgrade enforced");
