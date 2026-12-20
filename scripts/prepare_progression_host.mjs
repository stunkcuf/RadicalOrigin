// Assemble two complete, mutually compatible, secret-free Worker module sets
// locally. Refuse missing/changed binaries or an existing output folder.
// No API calls or deployment. Use only with the original private bindings.
import assert from "node:assert/strict";
import {createHash} from "node:crypto";
import {readFileSync,mkdirSync,writeFileSync,existsSync} from "node:fs";
import {join,resolve} from "node:path";
import {validateNative} from "./release_identity.mjs";
import * as candidate from "../hosting/cloudflare/candidates/3045.mjs";
import * as recovery from "../hosting/cloudflare/fallback/v12-build.mjs";

const root=new URL("../",import.meta.url);
const read=name=>readFileSync(new URL(name,root));
const hash=bytes=>createHash("sha256").update(bytes).digest("hex");
const [windowsPath,newTailPath,oldTailPath,outputPath]=process.argv.slice(2);
assert([windowsPath,newTailPath,oldTailPath,outputPath].every(Boolean)&&process.argv.length===6,
  "Usage: node scripts/prepare_progression_host.mjs WINDOWS_PCK CANDIDATE_TAIL RECOVERY_TAIL NEW_DIR");
const output=resolve(outputPath);
assert(!existsSync(output),"Refusing to overwrite staging directory");
const m=JSON.parse(read("updates/candidates/3045.json"));
const windows=readFileSync(windowsPath);
assert.equal(windows.length,m.windows.bytes);
assert.equal(hash(windows),m.windows.sha256);
assert.equal(windows.subarray(0,4).toString(),"GDPC");
assert.deepEqual(candidate.pack,{build:m.build,...m.windows,chunkBytes:720000});
assert.deepEqual(candidate.native,m.native);
assert.deepEqual(recovery.pack,{build:3019,...m.recovery.historicalWindows,chunkBytes:720000});
assert.deepEqual(recovery.native,m.recovery.native);
assert.equal(m.recovery.stateSchema,12);
const specs=[
  ["candidate",candidate,"candidates/3045.mjs",readFileSync(newTailPath)],
  ["recovery",recovery,"fallback/v12-build.mjs",readFileSync(oldTailPath)]
];
const modules=["worker.mjs","admission.mjs","entry.mjs","state.mjs","checkpoint.mjs"];
const state=read("hosting/cloudflare/state.mjs");
assert(state.includes(Buffer.from("[10,11,12]")),"Missing v12 storage compatibility");
const host=read("hosting/cloudflare/host.mjs");
const receipt={scope:"local artifact assembly only, not deployed",variants:{}};
for(const [label,spec,pin,tail] of specs) {
  validateNative(spec.pack,spec.native,tail);
  const parts=[];
  for(let n=0;n<spec.partCount;n++) {
    const part=spec.part(n), chunk=tail.subarray(n*spec.native.chunkBytes,(n+1)*spec.native.chunkBytes);
    assert.equal(chunk.length,part.bytes);
    parts.push({...part,sha256:hash(chunk)});
  }
  assert.equal(parts.reduce((n,p)=>n+p.bytes,0),tail.length);
  assert.equal(new Set(parts.map(p=>p.key)).size,parts.length);
  const files=Object.fromEntries(modules.map(name=>[name,read("hosting/cloudflare/"+name)]));
  files["host.txt"]=host;
  files["build.mjs"]=read("hosting/cloudflare/"+pin);
  receipt.variants[label]={pack:spec.pack,native:spec.native,checkpointKey:spec.checkpointKey,
    modules:Object.fromEntries(Object.entries(files).map(([name,bytes])=>[name,hash(bytes)])),parts};
}
assert.notEqual(candidate.checkpointKey,recovery.checkpointKey);
assert.equal(receipt.variants.candidate.modules["state.mjs"],receipt.variants.recovery.modules["state.mjs"]);
// All validation succeeds before writing anything.
mkdirSync(output,{mode:0o700});
for(const [label,spec,pin,tail] of specs) {
  const dir=join(output,label),chunks=join(dir,"parts");
  mkdirSync(dir);mkdirSync(chunks);
  for(const name of modules) writeFileSync(join(dir,name),read("hosting/cloudflare/"+name),{flag:"wx"});
  writeFileSync(join(dir,"host.txt"),host,{flag:"wx"});
  writeFileSync(join(dir,"build.mjs"),read("hosting/cloudflare/"+pin),{flag:"wx"});
  for(let n=0;n<spec.partCount;n++) {
    const part=spec.part(n), chunk=tail.subarray(n*spec.native.chunkBytes,(n+1)*spec.native.chunkBytes);
    writeFileSync(join(chunks,part.key),chunk,{flag:"wx"});
    assert.equal(hash(readFileSync(join(chunks,part.key))),receipt.variants[label].parts[n].sha256);
  }
}
writeFileSync(join(output,"receipt.json"),JSON.stringify(receipt,null,2)+"\n",{flag:"wx"});
console.log("PASS: exact 3045 and v12 recovery parts staged/read back locally; both seven-module Worker sets use identical v12 state validation");
