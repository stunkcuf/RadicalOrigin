import assert from "node:assert/strict";
import {validateEvidence} from "../scripts/verify_host_readiness.mjs";
import {pack,native} from "../hosting/cloudflare/build.mjs";

// Generic fixture deliberately independent of a historical production version.
const t=1700000000000, version="12345678-1234-1234-1234-123456789abc";
const good={
  schema:"eldryth-host-readiness-v1",scope:"host-readiness-only",
  release:{build:pack.build,packSha256:pack.sha256,nativeSha256:native.executableSha256},
  deployment:{id:"23456789-1234-1234-1234-123456789abc",version,percentage:100,
    deployedAt:t,bindingsPreserved:true,runtimePreserved:true,
    modules:["admission.mjs","build.mjs","checkpoint.mjs","entry.mjs","host.txt","state.mjs","worker.mjs"].map(name=>({name,match:true}))},
  checkpoint:{packSha256:pack.sha256,archivedAt:t+1,bytes:1024},
  instance:{state:"running",startedAt:t+2},
  publicHealth:"ready",receipt:{ready:true,switched:true,status:101,denied:403,checkpoint:true,time:t+5},
  observedAt:t+10,probeEnd:t+300000,testEnd:t+600000
};
const check=e=>validateEvidence(e,pack,native,version);
assert.equal(check(good).build,pack.build);
const rejected=[
  [e=>e.scope="two-home-verified",/player session/],
  [e=>e.release.build++,/Build mismatch/],
  [e=>e.release.nativeSha256="bad",/Native executable mismatch/],
  [e=>e.deployment.version=e.deployment.id,/Unexpected active version/],
  [e=>e.deployment.percentage=50,/wholly active/],
  [e=>e.deployment.bindingsPreserved=false,/Bindings changed/],
  [e=>e.deployment.runtimePreserved=false,/Runtime changed/],
  [e=>e.deployment.modules.pop(),/Incomplete/],
  [e=>e.deployment.modules[0].match=false,/readback differs/],
  [e=>e.instance.state="stopped",/not running/],
  [e=>e.publicHealth="idle",/not ready/],
  [e=>e.receipt.ready=false,/Authority was not ready/],
  [e=>e.receipt.switched=false,/did not switch/],
  [e=>e.receipt.status=503,/upgrade did not succeed/],
  [e=>e.receipt.denied=101,/not rejected/],
  [e=>e.receipt.checkpoint=false,/acknowledge checkpoint/],
  [e=>e.checkpoint.packSha256="bad",/Wrong upgrade checkpoint/],
  [e=>e.checkpoint.bytes=0,/invalid checkpoint/],
  [e=>e.checkpoint.archivedAt=t+3,/must precede/],
  [e=>e.receipt.time=t-1,/Stale or future/],
  [e=>e.receipt.time=t+11,/Stale or future/],
  [e=>e.probeEnd=t+4,/outside authorized/],
  [e=>e.testEnd=t+9,/outside authorized/],
  [e=>e.probeEnd=t+300001,/not bounded/],
  [e=>e.observedAt=t+400000,/not contemporaneous/],
  [e=>e.observedAt="now",/Invalid observation/]
];
for(const [mutate,pattern] of rejected) {
  const e=structuredClone(good);
  mutate(e);
  assert.throws(()=>check(e),pattern);
}
console.log("PASS: valid readiness evidence accepted; "+rejected.length+" contradictory, stale or incomplete observations rejected.");
