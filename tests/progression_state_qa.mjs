import assert from "node:assert/strict";
import { seed, boot, advance, ledger, world } from "../hosting/cloudflare/state.mjs";
const id="a".repeat(64), other="b".repeat(64);
const hero={name:"Aster",people:4,style:1,supplies:[2,1,0]};
const friend={name:"Briar",people:2,style:0,supplies:[0,0,0]};
let current=boot(seed([id,other]),"fixture");
current=advance(current,"fixture",{seq:1,file:"",data:""});
const write=body=>advance(current,"fixture",{seq:current.seq+1,file:ledger,data:JSON.stringify(body)});
current=write({version:11,profiles:{[id]:hero,[other]:friend}});
const old=current;
const realm={version:12,profiles:{[id]:{...hero,advancement:[100,1,0,0]},[other]:{...friend,advancement:[0,0,0,0]}}};
for(const a of [[99,1,0,0],[19001,0,0,0],[19000,7,7,7],[100,0,0,1.5],[100,true,0,0],null]){
 assert.throws(()=>write({...realm,profiles:{...realm.profiles,[id]:{...hero,advancement:a}}}));
}
current=write(realm);
assert.equal(current.files[world],old.files[world]);
assert.equal(current.files[world+"."+id+".fog"],old.files[world+"."+id+".fog"]);
assert.throws(()=>write(JSON.parse(old.files[ledger])));
assert.throws(()=>write({...realm,profiles:{...realm.profiles,[id]:{...hero,advancement:[100,0,1,0]}}}));
assert.throws(()=>write({...realm,profiles:{...realm.profiles,[id]:{...hero,advancement:[99,0,0,0]}}}));
assert.deepEqual(JSON.parse(boot(current,"restart").files[ledger]),realm);
console.log("PASS: hosted v12 candidate validates XP, rank funding, integer caps, monotonic progress and preserved maps on cold restart");
