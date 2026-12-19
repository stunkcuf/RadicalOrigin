// Exercise the real release manifest and redacted hosted receipts, not fake
// player data. Tamper independently with each release/maintenance guard.
import assert from "node:assert/strict";
import {createHash} from "node:crypto";
import {readFileSync} from "node:fs";
import {validatePromotion} from "../scripts/verify_host_promotion.mjs";
import {validatedRelease} from "../scripts/release_identity.mjs";
import {native} from "../hosting/cloudflare/build.mjs";

const read=f=>JSON.parse(readFileSync(new URL(f,import.meta.url),"utf8"));
const base=read("../hosting/cloudflare/evidence/3016-promotion.json");
const prev=read("../hosting/cloudflare/evidence/3015-readiness.json");
const current=read("../hosting/cloudflare/evidence/3016-readiness.json");
const tail=readFileSync(new URL("../updates/linux/authority-tail.pck",import.meta.url));
const channel=validatedRelease();
// Once a new candidate changes the tracked tail, this historical receipt
// cannot attest to it. Generate an explicitly synthetic in-memory fixture
// for regression testing only; never write it back as hosted evidence.
if(channel.build!==base.release.build) {
  assert(channel.build>base.release.build);
  current.release={build:channel.build,packSha256:channel.sha256,nativeSha256:native.executableSha256};
  current.checkpoint.packSha256=channel.sha256;
  base.release={build:channel.build,tailSha256:native.sha256,tailBytes:native.bytes,executableSha256:native.executableSha256};
  base.parts=Array.from({length:Math.ceil(tail.length/native.chunkBytes)},(_,i)=>{
    const bytes=tail.subarray(i*native.chunkBytes,(i+1)*native.chunkBytes);
    return {key:"linux-tail-"+native.sha256+"-"+i,bytes:bytes.length,
      sha256:createHash("sha256").update(bytes).digest("hex"),readbackMatched:true,created:true};
  });
  console.log("Synthetic current-release fixture; no host promotion is inferred.");
}
const before=prev.deployment.version, after=current.deployment.version;
const check=(p=base,o=prev,c=current,t=tail,expectedOld=before,expectedNew=after)=>
  validatePromotion(p,o,c,channel,native,t,expectedOld,expectedNew);
assert.equal(check().parts,base.parts.length);
const cases=[
  p=>p.scope="player-session",
  p=>p.release.build--,
  p=>p.release.tailBytes--,
  p=>p.release.tailSha256="0".repeat(64),
  p=>p.release.executableSha256="1".repeat(64),
  p=>p.previous.publicHealth="ready",
  p=>p.previous.instanceState="running",
  p=>p.previous.percentage=50,
  p=>p.previous.deployment=p.promotion.id,
  p=>p.previous.version=p.promotion.version,
  p=>p.candidate.bindingsPreserved=false,
  p=>p.candidate.runtimePreserved=false,
  p=>p.candidate.deadline+=1000,
  p=>p.candidate.previewsEnabled=true,
  p=>p.candidate.workersDevEnabled=false,
  p=>p.candidate.probeEnd+=1,
  p=>p.promotion.version=p.previous.version,
  p=>p.promotion.percentage=50,
  p=>p.promotion.deployedAt-=1,
  p=>p.parts.pop(),
  p=>p.parts.push(p.parts[0]),
  p=>p.parts[1]=p.parts[0],
  p=>p.parts[0].key+="bad",
  p=>p.parts[0].bytes--,
  p=>p.parts[0].sha256="0".repeat(64),
  p=>p.parts[0].readbackMatched=false,
  p=>delete p.parts[0].created,
];
for(const mutate of cases) {
  const p=structuredClone(base); mutate(p); assert.throws(()=>check(p));
}
const damaged=Buffer.from(tail); damaged[0]^=1;
assert.throws(()=>check(base,prev,current,damaged));
assert.throws(()=>check(base,prev,current,tail,after,after));
assert.throws(()=>check(base,prev,current,tail,before,before));
const badPrev=structuredClone(prev); badPrev.receipt.status=403;
assert.throws(()=>check(base,badPrev));
const badCurrent=structuredClone(current); badCurrent.testEnd+=1000;
assert.throws(()=>check(base,prev,badCurrent));
const validReuse=structuredClone(base); validReuse.parts[0].created=false;
assert.equal(check(validReuse).parts,base.parts.length);
console.log("PASS: valid exact promotion, immutable reuse, "+(cases.length+5)+" inconsistent observations rejected");
