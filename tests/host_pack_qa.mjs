// Real host entrypoint, isolated test bytes. Failure must occur before any
// state download or server spawn. No real TLS keys, credentials or vault.
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import {gzipSync} from "node:zlib";
import {createHash} from "node:crypto";
import {native as pack} from "../hosting/cloudflare/build.mjs";

const mode=process.argv[2];
assert(["corrupt","truncated","oversize","wrong-header","missing"].includes(mode));
const game=fs.readFileSync(new URL("../updates/linux/authority-tail.pck",import.meta.url));
const sha=b=>createHash("sha256").update(b).digest("hex");
assert.equal(sha(game),pack.sha256);
const root=fs.mkdtempSync(path.join(os.tmpdir(),"host-pack-qa-"));
const marker=root+"/spawned";
const runtime=Buffer.from("#!/bin/sh\ntouch "+marker+"\n");
process.env.TMPDIR=root;
process.env.TEST_END=String(Date.now()+30000);
process.env.GAME_PACK_BYTES=String(pack.bytes);
process.env.GAME_PACK_SHA256=pack.sha256;
let touchedState=false;
globalThis.fetch=async url=>{
  if(url==="http://vault.internal/binary") return new Response(gzipSync(runtime));
  if(url==="http://vault.internal/game") {
    if(mode==="missing") return new Response(null,{status:503});
    const bytes=mode==="truncated"?game.subarray(0,game.length-1):
      mode==="oversize"?Buffer.concat([game,Buffer.from([0])]):Buffer.from(game);
    if(mode==="corrupt") bytes[100]^=1;
    return new Response(bytes,{headers:{"Content-Length":String(mode==="wrong-header"?pack.bytes-1:pack.bytes)}});
  }
  touchedState=true;
  throw Error("Unexpected state access");
};
const host=fs.readFileSync(new URL("../hosting/cloudflare/host.mjs",import.meta.url),"utf8")
  .replace("e9698110dde51053067832e82d24a9a0fda2e494f4f1dd1ff481ada70f071728",sha(runtime));
try {
  await assert.rejects(import("data:text/javascript;base64,"+Buffer.from(host).toString("base64")),
    /Wrong pack size|Oversized pack|Wrong game pack|Vault refused operation/);
  assert(!touchedState && !fs.existsSync(marker));
  console.log("PASS: "+mode+" pack refused before state access or authority execution");
} finally {fs.rmSync(root,{recursive:true,force:true});}
process.exit(0);
