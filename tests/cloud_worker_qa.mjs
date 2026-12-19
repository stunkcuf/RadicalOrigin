// Exercise the exact Worker modules on Node 24 with local runtime substitutes.
// No external requests, no real accounts or credentials, no Cloudflare runtime.
import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import {resolve,join as pathJoin} from "node:path";
import {pathToFileURL} from "node:url";
import {registerHooks} from "node:module";
import {createHash} from "node:crypto";
import {validateAuthority,validateNative,validatedRelease} from "../scripts/release_identity.mjs";
import {ledger} from "../hosting/cloudflare/state.mjs";

// Optional locally assembled candidate/recovery module directory. This
// exercises staged modules and exact chunk files without changing the
// published release guard or the live Worker.
const stage=process.argv[3]==="--staging"?resolve(process.argv[4]):null;
const stageFile=name=>pathToFileURL(pathJoin(stage,name)).href;
const {pack,native,part,partCount,checkpointKey}=await import(stage?stageFile("build.mjs"):"../hosting/cloudflare/build.mjs");
const fixture=process.argv[2]==="--fixture";
const packed=fixture?Buffer.alloc(50*720000+461661,43):readFileSync(process.argv[2]);
const game=stage?Buffer.concat(Array.from({length:partCount},(_,i)=>readFileSync(pathJoin(stage,"parts",part(i).key)))):readFileSync(new URL("../updates/linux/authority-tail.pck",import.meta.url));
const sha=b=>createHash("sha256").update(b).digest("hex");
if(!fixture) assert.equal(sha(packed),"3b33a7a02f85d82037f3da878efe90e97f9887bd1a043521c1bc5d83a9a1f744");
if(!stage) validateAuthority(validatedRelease(),pack);
validateNative(stage?pack:validatedRelease(),native,game);
const host=readFileSync(stage?pathJoin(stage,"host.txt"):new URL("../hosting/cloudflare/host.mjs",import.meta.url),"utf8");
registerHooks({
  resolve(spec,ctx,next) {
    if(spec==="cloudflare:workers" || spec==="./host.txt")
      return {shortCircuit:true,url:"fixture:"+spec};
    return next(spec,ctx);
  },
  load(url,ctx,next) {
    if(url.startsWith("fixture:")) return {shortCircuit:true,format:"module",
      source:url.endsWith("host.txt")?"export default "+JSON.stringify(host):
        "export class DurableObject {constructor(ctx,env){this.ctx=ctx;this.env=env}} export class WorkerEntrypoint extends DurableObject {}"};
    return next(url,ctx);
  }
});
const {default:worker,Eldryth,Vault}=await import(stage?stageFile("worker.mjs"):"../hosting/cloudflare/worker.mjs");
let vault,realm,alarm,starts=0,synced=false,playing=false,upgrade=false,missingPart=-1;
const data=new Map(),archives=new Map();
let blockArchive=false, corruptArchive=false;
const env={
  TEST_END:String(Date.now()+100000),LOCAL_KEY:"fixture",LOCAL_CERT:"fixture",
  ELDRYTH_GATE_HASHES:JSON.stringify([sha("b".repeat(64))]),
  ELDRYTH:{getByName(name){assert.equal(name,"eldryth");return realm;}},
  BUILDS:{async put(key,bytes,options) {
    assert(key.startsWith("private/checkpoint/"+pack.sha256+"/"));
    assert.equal(options.onlyIf.get("If-None-Match"),"*");
    if(blockArchive || archives.has(key)) return null;
    archives.set(key,new Uint8Array(bytes));
    return {etag:"created"};
  },async get(key){
    if(key.startsWith("private/checkpoint/")) {
      if(blockArchive || !archives.has(key)) return null;
      const bytes=archives.get(key).slice();
      if(corruptArchive) bytes[80]^=1;
      return new Blob([bytes]);
    }
    const i=Number(key.split("-").at(-1));
    if(key.startsWith("linux-tail-")) {
      const item=part(i);
      assert.equal(key,item.key);
      if(i===missingPart) return null;
      return new Blob([game.subarray(i*native.chunkBytes,i*native.chunkBytes+item.bytes)]);
    }
    assert.equal(key,"boot-3b33a7a02f85d820-720000-"+i);
    return new Blob([packed.subarray(i*720000,(i+1)*720000)]);
  }}
};
const storage={
  async get(k){return structuredClone(data.get(k));},
  async put(k,v){data.set(k,structuredClone(v));},
  async transaction(fn){
    const before=structuredClone(data),due=alarm;
    try {return await fn(storage);} catch(e) {
      data.clear(); for(const [k,v] of before) data.set(k,v);
      alarm=due; throw e;
    }
  },
  async sync(){synced=true;},
  async getAlarm(){return alarm??null;},
  async setAlarm(t){alarm=t;}
};
const container={
  running:false,
  async interceptOutboundHttp(host,v){assert.equal(host,"vault.internal");vault=v;},
  start(opts){
    assert.equal(opts.enableInternet,false);
    assert.equal(opts.entrypoint.at(-1),host);
    assert.equal(opts.image,"cloudflare/debian-trixie");
    assert.equal(opts.env.GAME_PACK_SHA256,native.sha256);
    assert.equal(opts.env.GAME_PACK_BYTES,String(native.bytes));
    assert.equal(opts.env.NATIVE_SHA256,native.executableSha256);
    starts++;
    this.running=true;
  },
  getTcpPort(n){
    assert.equal(n,8080);
    return {async fetch(req){
      if(req==="http://container/ready") return new Response(null,{headers:{"X-Eldryth-Active":playing?"1":"0"}});
      assert.equal(req.headers.has("Authorization"),false);
      assert.equal(req.url,"http://container/");
      return upgrade?{status:101,webSocket:{}}:new Response("private port");
    }};
  },
  destroy(){this.running=false;}
};
realm=new Eldryth({storage,container,blockConcurrencyWhile:fn=>fn(),exports:{Vault:ctx=>new Vault(ctx,env)}},env);
const join=(token="b")=>worker.fetch(new Request("https://realm.example/",{
  headers:{Authorization:"Bearer "+token.repeat(64),Upgrade:"websocket"}}),env);
assert.equal((await join("c")).status,403);
assert.equal((await join()).status,503);
assert.equal(starts,0);
const pool=["a".repeat(64),"f".repeat(64)];
env.INITIAL_POLICY=JSON.stringify(pool.map(x=>sha(x)));
assert.equal(await (await join()).text(),"private port");
assert.equal(await (await join()).text(),"private port");
assert.equal(starts,1);
const enroll=(device,invite="e")=>worker.fetch(new Request("https://realm.example/join",{
  method:"POST",headers:{Authorization:"Bearer "+invite.repeat(64),"X-Eldryth-Install":device.repeat(64)}}),env);
env.LAUNCH_HASH=sha("e".repeat(64));
env.INSTALL_POOL=JSON.stringify(pool);
const old=env.ELDRYTH_GATE_HASHES;
env.ELDRYTH_GATE_HASHES=JSON.stringify(pool.map(x=>sha(sha("Eldryth/Gateway/1/"+x))));
assert.equal((await enroll("1","c")).status,403);
assert.equal(await (await enroll("1")).text(),pool[0]);
assert.equal(await (await enroll("2")).text(),pool[1]);
assert.equal((await enroll("3")).status,409);
assert.equal(await (await enroll("1")).text(),pool[0]);
assert.equal((await enroll("z")).status,403);
env.INSTALL_POOL=JSON.stringify(pool.toReversed());
assert.equal((await enroll("1")).status,503);
env.ELDRYTH_GATE_HASHES=old;
console.log("PASS: group invite, separate heroes, returning installation, full realm, invalid invite and pool change");
assert(alarm<=Date.now()+10000 && data.get("warmUntil")>Date.now()+75000);
data.set("warmUntil",0);
alarm=Number(env.TEST_END);
assert.equal((await join("c")).status,403);
assert.equal(data.get("warmUntil"),0);
upgrade=true;
assert.equal((await join()).status,101);
upgrade=false;
assert(data.get("warmUntil")>Date.now()+75000 && alarm<=Date.now()+10000);
playing=true;
data.set("warmUntil",Date.now()-1);
await realm.alarm();
assert(data.get("warmUntil")>Date.now()+75000 && alarm<=Date.now()+10000);
playing=false;
const grace=data.get("warmUntil");
await realm.alarm();
assert.equal(data.get("warmUntil"),grace);
assert.equal(starts,1);
const call=(v,path,msg)=>v.fetch(new Request("http://vault.internal/"+path,
  msg?{method:"POST",body:JSON.stringify(msg)}:{}));
assert.equal(sha(await (await call(vault,"binary")).bytes()),sha(packed));
const gameResponse=await call(vault,"game");
assert.equal(gameResponse.headers.get("Content-Length"),String(native.bytes));
assert.equal(sha(await gameResponse.bytes()),native.sha256);
assert.equal(partCount,Math.ceil(native.bytes/native.chunkBytes));
missingPart=4;
await assert.rejects((await call(vault,"game")).bytes());
missingPart=-1;
const handshake={seq:1,file:"",data:""};
assert.equal((await (await call(vault,"commit",handshake)).json()).seq,1);
assert(synced);
// Model progress made by the old Worker and a first upgrade: two
// existing device assignments, one existing profile, unchanged policy.
const id=data.get("realm").policy[0];
const savedHero={name:"Existing",people:2,style:0,ore:4,story:[1025]};
const payload=JSON.stringify({version:10,profiles:{[id]:savedHero}});
assert.equal((await (await call(vault,"commit",{seq:2,file:ledger,data:payload})).json()).seq,2);
if(stage) {
  const advanced=JSON.stringify({version:12,profiles:{[id]:{...savedHero,supplies:[2,1,0],advancement:[130,1,0,0]}}});
  assert.equal((await (await call(vault,"commit",{seq:3,file:ledger,data:advanced})).json()).seq,3);
  const downgraded=JSON.stringify({version:12,profiles:{[id]:{...savedHero,supplies:[2,1,0],advancement:[65,0,0,0]}}});
  await assert.rejects(call(vault,"commit",{seq:4,file:ledger,data:downgraded}));
  assert.equal(data.get("realm").files[ledger],advanced);
}
data.delete(checkpointKey); // Earlier version had no checkpoint key.
const prior=structuredClone(data.get("realm")), seats=structuredClone(data.get("seats"));
const stale=vault;
container.running=false;
delete env.INITIAL_POLICY;
await realm.alarm();
assert.equal(starts,2);
assert.equal(data.get("warmUntil"),grace);
const backup=data.get(checkpointKey);
assert.deepEqual(backup.record,prior);
assert.deepEqual(backup.seats,seats);
assert.deepEqual(data.get("realm").files,prior.files);
const archived=Array.from(archives.values()).map(b=>JSON.parse(new TextDecoder().decode(b)));
assert(archived.some(a=>a.record.generation===prior.generation && JSON.stringify(a.seats)===JSON.stringify(seats)));
assert.deepEqual(data.get("seats"),seats);
assert.equal(data.get("realm").seq,0);
assert.notEqual(data.get("realm").generation,prior.generation);
assert(data.get("lastRecovery")>0);
assert.equal((await join()).status,200);
assert.equal(starts,2);
await assert.rejects(call(stale,"state"));
await assert.rejects(call(stale,"commit",handshake));
data.set("warmUntil",Date.now()-1);
await realm.alarm();
assert.equal(alarm,Number(env.TEST_END));
container.running=false;
await realm.alarm();
assert.equal(starts,2);
// Restart with missing assignments must leave the ledger and backup intact.
data.delete("seats");
const fenced=structuredClone(data.get("realm"));
assert.equal((await join()).status,503);
assert.deepEqual(data.get("realm"),fenced);
assert.deepEqual(data.get(checkpointKey),backup);
data.set("seats",seats);
blockArchive=true;
assert.equal((await join()).status,503);
assert.equal(starts,2);
assert.deepEqual(data.get("realm").files,prior.files);
assert.deepEqual(data.get("seats"),seats);
blockArchive=false;
corruptArchive=true;
assert.equal((await join()).status,503);
assert.equal(starts,2);
corruptArchive=false;
assert.equal((await join()).status,200);
assert.equal(starts,3);
assert.deepEqual(data.get(checkpointKey),backup);
console.log("PASS: pinned pack reconstruction, missing part rejected, atomic pre-upgrade hero/seat backup, missing assignments fail closed, verified independent mock archive, missing/corrupt archive blocks boot, backup never overwritten");
container.running=true;
console.log("PASS: enrollment, upgrade, active socket renews, empty host drains, bounded recovery, idle stays asleep");
const end=env.TEST_END;
env.TEST_END="0";
await realm.alarm();
env.TEST_END=end;
assert(!container.running);
data.delete("realm");
env.INITIAL_POLICY=JSON.stringify(["d".repeat(64)]);
assert.equal((await join()).status,503);
assert.equal(starts,3);
env.TEST_END="0";
assert.equal((await join()).status,503);
console.log("PASS: local Worker contract, deny, one boot, 51 runtime parts ("+(fixture?"synthetic bytes":"pinned gzip")+"), "+partCount+" exact game parts, sync, stale writer, alarm, missing realm and expiry");
