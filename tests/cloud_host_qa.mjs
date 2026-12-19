// Exercise the managed host entrypoint with local file-backed vault calls.
// The child, proxy and private TLS server are real. No Cloudflare credentials.
import fs from "node:fs";
import assert from "node:assert/strict";
import {gzipSync} from "node:zlib";
import {createHash} from "node:crypto";
import {pack,native} from "../hosting/cloudflare/build.mjs";
import {validateNative} from "../scripts/release_identity.mjs";
import {advance,boot,seed,ledger} from "../hosting/cloudflare/state.mjs";

const [binary,dir,phase,packPath,pinPath]=process.argv.slice(2);
const sha=b=>createHash("sha256").update(b).digest("hex");
const fixture=process.env.ELDRYTH_HOST_FIXTURE==="1";
// Test-only exact native descriptor override. Both the pack and the
// reconstructed executable are still verified by the real host.
assert(!pinPath || (!fixture && packPath));
const pinned=pinPath?JSON.parse(fs.readFileSync(pinPath,"utf8")):native;
const game=fs.readFileSync(pinPath?packPath:fixture?(packPath??new URL("../updates/windows/game.pck",import.meta.url)):new URL("../updates/linux/authority-tail.pck",import.meta.url));
if(pinPath) validateNative({build:pinned.build},pinned,game);
// Explicitly allow a previous pack only in the local upgrade drill.
const descriptor=fixture && (phase==="first" || phase==="rollback")
  ? {sha256:sha(game),bytes:game.length}:fixture?pack:pinned;
if(phase!=="reject") assert.equal(sha(game),descriptor.sha256);
assert.equal(game.length,descriptor.bytes);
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
if(phase==="second" || phase==="rollback") {
  const data=JSON.parse(state.files[ledger]);
  assert.equal(Object.keys(data.profiles).length,2);
  Object.values(data.profiles)[0].name="other";
  assert.throws(()=>advance(initial,generation,{seq:2,file:ledger,data:JSON.stringify(data)}));
  assert.throws(()=>advance(initial,generation,{seq:2,file:ledger,data:'{"version":10,"profiles":{}}'}));
}
store(state);
globalThis.fetch=async(url,{body})=>{
  if(url==="http://vault.internal/binary") return new Response(gzipSync(fs.readFileSync(binary),{level:1}));
  if(url==="http://vault.internal/game") return new Response(game); // Model a streamed response without Content-Length.
  if(url==="http://vault.internal/state") return Response.json(load());
  assert.equal(url,"http://vault.internal/commit");
  const previous=load(), next=advance(previous,generation,JSON.parse(body));
  store(next);
  return Response.json({seq:next.seq,
    created:Object.keys(next.files).filter(k=>!Object.hasOwn(previous.files,k)),
    deleted:Object.keys(previous.files).filter(k=>!Object.hasOwn(next.files,k))});
};
process.env.TEST_END=String(Date.now()+600000);
process.env.LOCAL_CERT=fs.readFileSync(dir+"/tls/eldryth.crt","utf8");
process.env.LOCAL_KEY=fs.readFileSync(dir+"/tls/eldryth.key","utf8");
process.env.TMPDIR=process.env.XDG_DATA_HOME;
process.env.GAME_PACK_SHA256=descriptor.sha256;
process.env.GAME_PACK_BYTES=String(descriptor.bytes);
process.env.NATIVE_SHA256=pinned.executableSha256;
let host=fs.readFileSync(new URL("../hosting/cloudflare/host.mjs",import.meta.url),"utf8")
  .replace('proxy.listen(8080,"0.0.0.0");','proxy.listen(24880,"127.0.0.1",()=>console.log("Authority PID",child.pid,"\\nEldryth TLS ready"));');
// Production never substitutes this pin. The test-only wrapper uses the
// installed Godot 4.8 engine when the exact Linux export is unavailable.
if(fixture) {
  host=host.replace("e9698110dde51053067832e82d24a9a0fda2e494f4f1dd1ff481ada70f071728",sha(fs.readFileSync(binary)));
  const start=host.indexOf("// The release Linux export");
  const end=host.indexOf("const {files,policy}",start);
  assert(start>0 && end>start);
  host=host.slice(0,start)+'fs.writeFileSync(root+"/authority",bytes,{mode:0o700});\n'+host.slice(end);
  host=host.replace('["--headless","--","--eldryth-secure"','["--headless","--main-pack",root+"/game.pck","--","--eldryth-secure"');
}
assert(host.includes("24880") && !host.includes("0.0.0.0"));
await import("data:text/javascript;base64,"+Buffer.from(host).toString("base64"));
