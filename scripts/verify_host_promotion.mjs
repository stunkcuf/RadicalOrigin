// Offline verification of a redacted promotion record plus the readiness
// observation. Never query the host, touch player state, or deploy anything.
import assert from "node:assert/strict";
import {createHash} from "node:crypto";
import {readFileSync} from "node:fs";
import {pathToFileURL} from "node:url";
import {validatedRelease,validateAuthority,validateNative} from "./release_identity.mjs";
import {validateEvidence} from "./verify_host_readiness.mjs";
import {pack,native,part,partCount} from "../hosting/cloudflare/build.mjs";

const sha=b=>createHash("sha256").update(b).digest("hex");

export function validatePromotion(p,previous,current,channel,authority,tail,expectedPrevious,expectedActive) {
  assert.equal(p.schema,"eldryth-host-promotion-v1");
  assert.equal(p.scope,"immutable-release-promotion-only");
  assert.equal(authority.build,channel.build,"Authority and client differ");
  assert.equal(tail.length,authority.bytes,"Wrong native tail size");
  assert.equal(sha(tail),authority.sha256,"Wrong native tail bytes");
  assert.deepEqual(p.release,{build:channel.build,tailSha256:authority.sha256,
    tailBytes:authority.bytes,executableSha256:authority.executableSha256},"Wrong release");
  // The predecessor is historical. Its original artifact is independently
  // verified on its own checkout; here verify its receipt's internal coherence.
  validateEvidence(previous,{build:previous.release.build,sha256:previous.release.packSha256},
    {executableSha256:previous.release.nativeSha256},expectedPrevious);
  validateEvidence(current,channel,authority,expectedActive);
  assert(previous.release.build<channel.build,"Not a forward promotion");
  assert.notEqual(expectedPrevious,expectedActive,"Version did not change");
  assert.deepEqual(p.previous,{deployment:previous.deployment.id,version:expectedPrevious,
    percentage:100,instanceState:"stopped",publicHealth:"idle"},"Missing idle predecessor lease");
  assert.deepEqual(p.candidate,{version:expectedActive,bindingsPreserved:true,
    runtimePreserved:true,deadline:previous.testEnd,probeEnd:current.probeEnd,
    workersDevEnabled:true,previewsEnabled:false},"Candidate configuration changed");
  assert.equal(current.testEnd,previous.testEnd,"Playtest deadline changed");
  assert.deepEqual(p.promotion,{id:current.deployment.id,version:expectedActive,
    percentage:100,deployedAt:current.deployment.deployedAt},"Promotion identity differs");
  assert(current.deployment.deployedAt>previous.observedAt,"Promotion predates predecessor observation");

  const count=Math.ceil(tail.length/authority.chunkBytes);
  assert.equal(p.parts.length,count,"Missing or extra staged parts");
  assert.equal(new Set(p.parts.map(x=>x.key)).size,count,"Duplicate staged part");
  for(let n=0;n<count;n++) {
    const bytes=tail.subarray(n*authority.chunkBytes,(n+1)*authority.chunkBytes);
    const key="linux-tail-"+authority.sha256+"-"+n;
    const found=p.parts.find(x=>x.key===key);
    assert(found,"Missing staged part "+n);
    assert.equal(found.bytes,bytes.length,"Part size mismatch "+n);
    assert.equal(found.sha256,sha(bytes),"Part digest mismatch "+n);
    assert.equal(found.readbackMatched,true,"Missing remote byte readback "+n);
    assert.equal(typeof found.created,"boolean","Unknown part creation result");
  }
  return {build:channel.build,version:expectedActive,previous:expectedPrevious,
    parts:count,tailBytes:tail.length,scope:p.scope};
}

if(process.argv[1] && pathToFileURL(process.argv[1]).href===import.meta.url) {
  assert.equal(process.argv.length,7,
    "Usage: node scripts/verify_host_promotion.mjs PROMOTION.json PREVIOUS_READINESS.json CURRENT_READINESS.json EXPECTED_PREVIOUS_VERSION EXPECTED_ACTIVE_VERSION");
  const [promotion,previous,current,expectedPrevious,expectedActive]=process.argv.slice(2);
  const channel=validatedRelease(), tail=readFileSync(new URL("../updates/linux/authority-tail.pck",import.meta.url));
  validateAuthority(channel,pack);
  validateNative(channel,native,tail);
  assert.equal(partCount,Math.ceil(tail.length/native.chunkBytes));
  assert.equal(part(0).key,"linux-tail-"+native.sha256+"-0");
  const read=f=>JSON.parse(readFileSync(f,"utf8"));
  console.log("PASS: historical promotion and exact staged parts",JSON.stringify(validatePromotion(
    read(promotion),read(previous),read(current),channel,native,tail,expectedPrevious,expectedActive)));
  console.log("Operator observations only; not live availability or external Windows gameplay proof.");
}
