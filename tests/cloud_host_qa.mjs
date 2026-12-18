// Exercise the managed host entrypoint with local file-backed vault calls.
// The child, proxy and private TLS server are real. No Cloudflare credentials.
import fs from "node:fs";
import assert from "node:assert/strict";
import {gzipSync} from "node:zlib";
import {advance,boot,seed,ledger} from "../hosting/cloudflare/state.mjs";

const [binary,dir,phase]=process.argv.slice(2);
const disk=dir+"/test-vault.json";
const store=x=>{fs.writeFileSync(disk+".tmp",JSON.stringify(x));fs.renameSync(disk+".tmp",disk);};
const load=()=>JSON.parse(fs.readFileSync(disk));
const generation=crypto.randomUUID();
if(phase==="first") {
  assert(!fs.existsSync(disk));
  store(seed(JSON.parse(fs.readFileSync(dir+"/seed/eldryth_access.json"))));
}
const before=load();
const state=boot(before,generation);
const first={seq:1,file:"",data:""};
assert.throws(()=>advance(state,"stale",first));
assert.throws(()=>advance(state,generation,{...first,seq:2}));
const initial=advance(state,generation,first);
assert.throws(()=>advance(initial,generation,first));
assert.throws(()=>advance(initial,generation,{seq:2,file:"../outside",data:"bad"}));
if(phase==="second") {
  const data=JSON.parse(state.files[ledger]);
  assert.equal(Object.keys(data.profiles).length,2);
  Object.values(data.profiles)[0].name="other";
  assert.throws(()=>advance(initial,generation,{seq:2,file:ledger,data:JSON.stringify(data)}));
  assert.throws(()=>advance(initial,generation,{seq:2,file:ledger,data:'{"version":10,"profiles":{}}'}));
}
store(state);
globalThis.fetch=async(url,{body})=>{
  if(url==="http://vault.internal/binary") return new Response(gzipSync(fs.readFileSync(binary),{level:1}));
  if(url==="http://vault.internal/state") return Response.json(load());
  assert.equal(url,"http://vault.internal/commit");
  const previous=load(), next=advance(previous,generation,JSON.parse(body));
  store(next);
  return Response.json({seq:next.seq,created:Object.keys(next.files).filter(k=>!Object.hasOwn(previous.files,k))});
};
process.env.TEST_END=String(Date.now()+600000);
process.env.LOCAL_CERT=fs.readFileSync(dir+"/tls/eldryth.crt","utf8");
process.env.LOCAL_KEY=fs.readFileSync(dir+"/tls/eldryth.key","utf8");
process.env.TMPDIR=process.env.XDG_DATA_HOME;
const host=fs.readFileSync(new URL("../hosting/cloudflare/host.mjs",import.meta.url),"utf8")
  .replace('proxy.listen(8080,"0.0.0.0");','proxy.listen(24880,"127.0.0.1",()=>console.log("Authority PID",child.pid,"\\nEldryth TLS ready"));');
assert(host.includes("24880") && !host.includes("0.0.0.0"));
await import("data:text/javascript;base64,"+Buffer.from(host).toString("base64"));
