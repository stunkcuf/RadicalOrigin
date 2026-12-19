// Runs inside the managed Debian container. No player-supplied addresses,
// arguments, filenames or commands. Only the private Worker can reach 8080.
import fs from "node:fs";
import {spawn} from "node:child_process";
import {createHash} from "node:crypto";
import http from "node:http";
import tls from "node:tls";
import {gunzipSync} from "node:zlib";
import {setTimeout as sleep} from "node:timers/promises";
import {tmpdir} from "node:os";

process.umask(0o077);
const end = Number(process.env.TEST_END);
const duration = end-Date.now();
if (!(duration>0 && duration<=86400000)) throw Error("Expired test");
const root=fs.mkdtempSync(tmpdir()+"/eldryth-");
const home=root+"/godot/app_userdata/Radical Origins/";
fs.mkdirSync(home,{recursive:true});
let child;
function stop() { child?.kill("SIGKILL"); process.exit(1); }
process.on("SIGTERM",stop);
setTimeout(stop,duration);
async function vault(path,body) {
  const res=await fetch("http://vault.internal/"+path,{
    method:body?"POST":"GET",body,redirect:"error",signal:AbortSignal.timeout(body?1300:30000)
  });
  if (!res.ok) throw Error("Vault refused operation");
  return res;
}
const bytes=gunzipSync(await (await vault("binary")).bytes(),{maxOutputLength:110000000});
if (createHash("sha256").update(bytes).digest("hex")!=="e9698110dde51053067832e82d24a9a0fda2e494f4f1dd1ff481ada70f071728")
  throw Error("Wrong authority");
// Do not open player state until the replacement executable is verified.
// This descriptor arrives only from the trusted Worker, never a player.
const packHash=process.env.GAME_PACK_SHA256;
const packSize=Number(process.env.GAME_PACK_BYTES);
if(!/^[a-f0-9]{64}$/.test(packHash??"") || !Number.isSafeInteger(packSize) ||
   packSize<=0 || packSize>32000000) throw Error("Invalid pack descriptor");
const game=await vault("game");
// A streamed Worker response may use chunked transport. The pin and
// counted bytes are authoritative; reject a conflicting advertised length.
const advertised=game.headers.get("Content-Length");
if(advertised!==null && Number(advertised)!==packSize) throw Error("Wrong pack size");
const reader=game.body.getReader();
const hash=createHash("sha256");
let size=0;
const fd=fs.openSync(root+"/game.pck","wx",0o600);
try {
  while(true) {
    const {value,done}=await reader.read();
    if(done) break;
    size+=value.byteLength;
    if(size>packSize) throw Error("Oversized pack");
    hash.update(value);
    // writeFileSync uses a loop internally to handle partial writes.
    fs.writeFileSync(fd,value);
  }
} finally {
  fs.closeSync(fd);
}
if(size!==packSize || hash.digest("hex")!==packHash) throw Error("Wrong game pack");
// The release Linux export does not support --main-pack. Reconstruct
// exactly the official Godot Linux export from the original immutable ELF
// prefix and its new exported PCK+footer. Only the pck section size changes.
const tail=fs.readFileSync(root+"/game.pck");
if(tail.subarray(0,4).toString()!=="GDPC" || tail.subarray(-4).toString()!=="GDPC" ||
   tail.readBigUInt64LE(tail.length-12)!==BigInt(tail.length-12))
  throw Error("Malformed embedded pack");
const executable=Buffer.concat([bytes.subarray(0,75827976),tail]);
executable.writeBigUInt64LE(BigInt(tail.length),75826792);
if(!/^[a-f0-9]{64}$/.test(process.env.NATIVE_SHA256??"") ||
   createHash("sha256").update(executable).digest("hex")!==process.env.NATIVE_SHA256)
  throw Error("Wrong reconstructed authority");
fs.writeFileSync(root+"/authority",executable,{mode:0o700});
fs.unlinkSync(root+"/game.pck");
const {files,policy}=await (await vault("state")).json();
for (const [name,data] of Object.entries(files)) {
  if (!/^radical_realm_127_0_0_1_24781\.json(?:\.world(?:\.[a-f0-9]{64}\.fog)?)?$/.test(name))
    throw Error("Invalid file");
  fs.writeFileSync(home+name,data);
}
const cert=process.env.LOCAL_CERT;
fs.writeFileSync(home+"eldryth.crt",cert);
fs.writeFileSync(home+"eldryth.key",process.env.LOCAL_KEY);
fs.writeFileSync(home+"eldryth_host.server","127.0.0.1:24781\n");
fs.writeFileSync(home+"eldryth_access.json",JSON.stringify(policy));
fs.writeFileSync(home+"eldryth.live","");
child=spawn(root+"/authority",["--headless","--","--eldryth-secure","--live-checkpoints"],{
  env:{HOME:root,XDG_DATA_HOME:root,XDG_CONFIG_HOME:root,XDG_CACHE_HOME:root,LANG:"en_US.UTF-8"},
  stdio:["ignore","pipe","ignore"]
});
child.once("exit",stop);
child.once("error",stop);
// This header never leaves the private container boundary. Polling /ready
// must not itself count as playing or prevent an empty host going idle.
const sockets=new Set();
const proxy=http.createServer((req,res)=>{
  if(req.url!=="/ready") return res.writeHead(404).end();
  res.writeHead(200,{"X-Eldryth-Active":sockets.size?"1":"0","Cache-Control":"no-store"}).end();
});
proxy.on("upgrade",(req,socket,head)=>{
  socket.on("error",()=>socket.destroy());
  if (req.url!=="/" || req.headers.upgrade?.toLowerCase()!=="websocket") return socket.destroy();
  sockets.add(socket);
  socket.once("close",()=>sockets.delete(socket));
  const upstream=tls.connect({host:"127.0.0.1",port:24781,servername:"localhost",ca:cert},()=>{
    let wire="GET / HTTP/1.1\r\nHost: localhost:24781\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n";
    for (const k of ["sec-websocket-key","sec-websocket-version","sec-websocket-protocol"])
      if(req.headers[k]) wire+=k+": "+req.headers[k]+"\r\n";
    upstream.write(wire+"\r\n");
    if(head.length) upstream.write(head);
    upstream.pipe(socket).pipe(upstream);
  });
  upstream.on("error",()=>socket.destroy());
  upstream.on("close",()=>socket.destroy());
  socket.on("close",()=>upstream.destroy());
});
let ready=false,log="";
child.stdout.on("data",chunk=>{
  if (ready) return;
  log=(log+chunk).slice(-2048);
  if (log.includes("Eldryth TLS ready")) {
    ready=true;
    proxy.listen(8080,"0.0.0.0");
  }
});
setTimeout(()=>{if(!ready) stop();},15000);
try {
  for (let seq=1; ;seq++) {
    while(!fs.existsSync(home+"commit.pending")) await sleep(8);
    const msg=JSON.parse(fs.readFileSync(home+"commit.pending","utf8"));
    const file=msg.file;
    if(msg.seq!==seq || (seq===1 ? file!=="" : !Object.hasOwn(files,file))) stop();
    const data=file ? fs.readFileSync(home+file+".tmp","utf8") : "";
    if (Buffer.byteLength(data)!==msg.size) stop();
    const ack=await (await vault("commit",JSON.stringify({seq,file,data}))).json();
    if (ack.seq!==seq || !Array.isArray(ack.created) || !Array.isArray(ack.deleted)) stop();
    for(const key of ack.created) files[key]="";
	for(const key of ack.deleted) {
	  if(!Object.hasOwn(files,key)) stop();
	  delete files[key];
	  if(fs.existsSync(home+key)) fs.unlinkSync(home+key);
	}
    fs.unlinkSync(home+"commit.pending");
    fs.writeFileSync(home+"commit.ack",String(seq));
    fs.renameSync(home+"commit.ack",home+"commit.done");
  }
} catch { stop(); }
