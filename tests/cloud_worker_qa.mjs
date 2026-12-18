// Exercise the exact Worker modules on Node 24 with local runtime substitutes.
// No external requests, no real accounts or credentials, no Cloudflare runtime.
import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import {registerHooks} from "node:module";
import {createHash} from "node:crypto";

const packed=readFileSync(process.argv[2]);
const sha=b=>createHash("sha256").update(b).digest("hex");
assert.equal(sha(packed),"3b33a7a02f85d82037f3da878efe90e97f9887bd1a043521c1bc5d83a9a1f744");
const host=readFileSync(new URL("../hosting/cloudflare/host.mjs",import.meta.url),"utf8");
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
const {default:worker,Eldryth,Vault}=await import("../hosting/cloudflare/worker.mjs");
let vault,realm,alarm,starts=0,synced=false,playing=false,upgrade=false;
const data=new Map();
const env={
  TEST_END:String(Date.now()+100000),LOCAL_KEY:"fixture",LOCAL_CERT:"fixture",
  ELDRYTH_GATE_HASHES:JSON.stringify([sha("b".repeat(64))]),
  ELDRYTH:{getByName(name){assert.equal(name,"eldryth");return realm;}},
  BUILDS:{async get(key){
    const i=Number(key.split("-").at(-1));
    assert.equal(key,"boot-3b33a7a02f85d820-720000-"+i);
    return new Blob([packed.subarray(i*720000,(i+1)*720000)]);
  }}
};
const storage={
  async get(k){return structuredClone(data.get(k));},
  async put(k,v){data.set(k,structuredClone(v));},
  async transaction(fn){return fn(storage);},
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
const handshake={seq:1,file:"",data:""};
assert.equal((await (await call(vault,"commit",handshake)).json()).seq,1);
assert(synced);
const stale=vault;
container.running=false;
delete env.INITIAL_POLICY;
await realm.alarm();
assert.equal(starts,2);
assert.equal(data.get("warmUntil"),grace);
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
assert.equal(starts,2);
env.TEST_END="0";
assert.equal((await join()).status,503);
console.log("PASS: local Worker contract, deny, one boot, 51 parts, sync, stale writer, alarm, missing realm and expiry");
