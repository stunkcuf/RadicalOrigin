// Local release guard. No network, credentials, or state access.
import assert from "node:assert/strict";
import {readFileSync,writeFileSync,renameSync,unlinkSync} from "node:fs";
import {createHash} from "node:crypto";
import {fileURLToPath,pathToFileURL} from "node:url";

const repo=new URL("../",import.meta.url);
const file=name=>new URL(name,repo);
const read=name=>readFileSync(file(name),"utf8");
export function validateChannel(channel,data,game,launcher) {
  const sha=createHash("sha256").update(data).digest("hex");
  assert.equal(channel.format,"eldryth-win64-godot48-v1");
  assert(Number.isSafeInteger(channel.build) && channel.build>=3000 && channel.build<=999999999,"Invalid release build");
  assert(data.subarray(0,4).equals(Buffer.from("GDPC")) && data.length<=32000000,"Invalid authority game pack");
  assert.equal(channel.bytes,data.length,"Channel size differs from game pack");
  assert.equal(channel.sha256,sha,"Channel hash differs from game pack");
  assert.equal(Number(game.match(/^const BUILD=(\d+)$/m)?.[1]),channel.build,"Game advertisement differs from channel");
  assert.equal(Number(launcher.match(/^const FLOOR=(\d+)$/m)?.[1]),channel.build,"Launcher build differs from channel");
  assert.equal(launcher.match(/^const BASE="([a-f0-9]{64})"$/m)?.[1],sha,"Launcher fallback hash differs from channel");
}
export function validateAuthority(channel,pin) {
  for(const field of ["build","bytes","sha256"]) assert.equal(pin[field],channel[field],"Authority "+field+" differs from channel");
  assert.equal(pin.chunkBytes,720000,"Unexpected authority chunk size");
}
export function validateNative(channel,native,tail) {
  assert.equal(native.build,channel.build,"Native authority build differs from channel");
  assert.equal(native.chunkBytes,720000,"Unexpected native chunk size");
  assert.equal(native.bytes,tail.length,"Native tail size differs");
  assert.equal(native.sha256,createHash("sha256").update(tail).digest("hex"),"Native tail hash differs");
  assert(/^[a-f0-9]{64}$/.test(native.executableSha256),"Invalid native executable hash");
  assert(tail.length>16 && tail.length<=32000000 && tail.subarray(0,4).toString()==="GDPC" &&
    tail.subarray(-4).toString()==="GDPC" && tail.readBigUInt64LE(tail.length-12)===BigInt(tail.length-12),"Malformed native pack");
}
export function validatedRelease() {
  const channel=JSON.parse(read("updates/windows/channel.json"));
  validateChannel(channel,readFileSync(file("updates/windows/game.pck")),read("game/release_info.gd"),read("launcher/boot.gd"));
  return channel;
}
function regenerate(channel,source) {
  for(const [field,value] of Object.entries({build:channel.build,bytes:channel.bytes,sha256:JSON.stringify(channel.sha256)})) {
    const pattern=new RegExp('^  "?'+field+'"?:.*,$',"gm");
    const marker=source.indexOf("export const native");
    const head=marker<0?source:source.slice(0,marker);
    assert.equal([...head.matchAll(pattern)].length,1,"Unexpected descriptor shape: "+field);
    source=head.replace(pattern,"  "+field+":"+value+",")+(marker<0?"":source.slice(marker));
  }
  return source;
}
export async function main(write) {
  const channel=validatedRelease();
  const target=file("hosting/cloudflare/build.mjs");
  if(write) {
    const source=regenerate(channel,readFileSync(target,"utf8"));
    const temp=fileURLToPath(target)+".staging-"+process.pid;
    writeFileSync(temp,source,{flag:"wx"});
    try {renameSync(temp,fileURLToPath(target));} catch(e) {unlinkSync(temp);throw e;}
  }
  const {pack,native}=await import(target.href);
  validateAuthority(channel,pack);
  validateNative(channel,native,readFileSync(file("updates/linux/authority-tail.pck")));
  console.log("PASS: game announcement, Windows fallback, channel and native authority agree on build",channel.build,channel.bytes,channel.sha256);
}
if(process.argv[1] && pathToFileURL(process.argv[1]).href===import.meta.url) {
  assert(process.argv.length===2 || (process.argv.length===3 && process.argv[2]==="--write"),"Usage: node scripts/release_identity.mjs [--write]");
  await main(process.argv[2]==="--write");
}
