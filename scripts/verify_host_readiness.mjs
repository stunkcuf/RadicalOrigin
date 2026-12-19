// Validate a redacted operator observation, never a player session. Offline:
// this does not query Cloudflare, wake a server, or prove present availability.
import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import {pathToFileURL} from "node:url";
import {validatedRelease,validateAuthority,validateNative} from "./release_identity.mjs";
import {pack,native} from "../hosting/cloudflare/build.mjs";

const modules=["admission.mjs","build.mjs","checkpoint.mjs","entry.mjs","host.txt","state.mjs","worker.mjs"];
const uuid=/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const millis=x=>Number.isSafeInteger(x)&&x>0;

export function validateEvidence(e,channel,authority,expectedVersion) {
  assert.equal(e.schema,"eldryth-host-readiness-v1");
  assert.equal(e.scope,"host-readiness-only","A readiness probe cannot attest to a player session");
  const {release:r,deployment:d,instance:i,receipt:p,checkpoint:c}=e;
  assert.equal(r.build,channel.build,"Build mismatch");
  assert.equal(r.packSha256,channel.sha256,"Windows pack mismatch");
  assert.equal(r.nativeSha256,authority.executableSha256,"Native executable mismatch");
  assert(uuid.test(d.id)&&uuid.test(d.version),"Invalid deployment identity");
  assert.equal(d.version,expectedVersion,"Unexpected active version");
  assert.equal(d.percentage,100,"Deployment is not wholly active");
  assert.equal(d.bindingsPreserved,true,"Bindings changed");
  assert.equal(d.runtimePreserved,true,"Runtime changed");
  assert.deepEqual(d.modules.map(m=>m.name).sort(),modules,"Incomplete or duplicated module readback");
  assert(d.modules.every(m=>m.match===true),"Module readback differs");
  assert.equal(i.state,"running","Instance was not running");
  assert.equal(e.publicHealth,"ready","Public endpoint was not ready");
  assert.equal(p.ready,true,"Authority was not ready");
  assert.equal(p.switched,true,"Gateway did not switch protocols");
  assert.equal(p.status,101,"Authorized upgrade did not succeed");
  assert.equal(p.denied,403,"Invalid ticket was not rejected");
  assert.equal(p.checkpoint,true,"Authority did not acknowledge checkpoint");
  assert.equal(c.packSha256,channel.sha256,"Wrong upgrade checkpoint");
  assert(Number.isSafeInteger(c.bytes)&&c.bytes>0,"Empty or invalid checkpoint");
  const times=[d.deployedAt,c.archivedAt,i.startedAt,p.time,e.observedAt,e.probeEnd,e.testEnd];
  assert(times.every(millis),"Invalid observation timestamp");
  assert(d.deployedAt<=c.archivedAt && c.archivedAt<=i.startedAt,
    "Checkpoint must precede the new instance");
  assert(i.startedAt<=p.time && p.time<=e.observedAt,"Stale or future receipt");
  assert(p.time<=e.probeEnd && e.observedAt<=e.testEnd,"Probe outside authorized test");
  assert(e.probeEnd<=e.testEnd && e.probeEnd-d.deployedAt<=300000,
    "Probe was not bounded to five minutes");
  assert(e.observedAt-p.time<=300000,"Observation is not contemporaneous with receipt");
  return {build:r.build,version:d.version,observedAt:new Date(e.observedAt).toISOString(),scope:e.scope};
}

if(process.argv[1] && pathToFileURL(process.argv[1]).href===import.meta.url) {
  assert.equal(process.argv.length,4,"Usage: node scripts/verify_host_readiness.mjs EVIDENCE.json EXPECTED_ACTIVE_VERSION");
  const channel=validatedRelease();
  validateAuthority(channel,pack);
  validateNative(channel,native,readFileSync(new URL("../updates/linux/authority-tail.pck",import.meta.url)));
  const result=validateEvidence(JSON.parse(readFileSync(process.argv[2],"utf8")),channel,native,process.argv[3]);
  console.log("PASS: internally consistent historical readiness observation",JSON.stringify(result));
  console.log("Not a live availability check or a two-home Windows player/reconnect test.");
}
