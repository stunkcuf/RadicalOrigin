// Loopback-only adapter for the same Worker admission function. The TLS
// connection to the private authority is also certificate checked.
import {readFileSync,writeFileSync,existsSync} from "node:fs";
import {join} from "node:path";
import https from "node:https";
import net from "node:net";
import tls from "node:tls";
import assert from "node:assert/strict";
import {join as enroll,assign} from "../hosting/cloudflare/entry.mjs";
import {admit} from "../hosting/cloudflare/admission.mjs";

const [home, file] = process.argv.slice(2);
const hashes = readFileSync(file, "utf8");
function check(request, secret=hashes) {
  return admit(request, {ELDRYTH_GATE_HASHES:secret, ELDRYTH:{getByName(name) {
    assert.equal(name,"eldryth");
    return {fetch(clean) {
      assert.equal(clean.headers.has("Authorization"),false);
      assert.equal(clean.headers.has("Cookie"),false);
      return clean;
    }};
  }}});
}
const fake = {upgrade:"websocket",authorization:"Bearer "+"a".repeat(64)};
assert.equal((await check(new Request("https://localhost/", {headers:fake}))).status,403);
assert.equal((await check(new Request("https://localhost/", {headers:fake}),"bad")).status,503);
assert.equal((await check(new Request("https://localhost/", {headers:{upgrade:"websocket"}}))).status,401);
assert.equal((await check(new Request("https://localhost/?world=other", {headers:fake}))).status,404);
const cert = readFileSync(join(home,"eldryth.crt"));
const server = https.createServer({cert,key:readFileSync(join(home,"eldryth.key"))});
if (process.env.ELDRYTH_INSTALL_QA==="1") {
  const env=JSON.parse(readFileSync(file+".fixture","utf8"));
  const saved=file+".seats";
  const storage={
    async transaction(fn){return fn({
      async get(key){
        if(key==="realm") return {policy:JSON.parse(env.INITIAL_POLICY)};
        return existsSync(saved)?JSON.parse(readFileSync(saved,"utf8")):[];
      },
      async put(key,seats){assert.equal(key,"seats");writeFileSync(saved,JSON.stringify(seats));}
    });}
  };
  env.ELDRYTH={getByName(){return {enroll:device=>assign(storage,env,device)};}};
  server.on("request",async(req,res)=>{
    const r=await enroll(new Request("https://localhost"+req.url,{method:req.method,headers:req.headers}),env);
    res.writeHead(r.status,{"Cache-Control":"no-store"}).end(await r.text());
    console.log("Launcher enrollment",r.status);
  });
}
// A test can cut just the client half and leave the original authority
// socket open through the first retry. No control route or real credential.
const connections = new Map();
if(process.argv[4]==="--local-bridge") process.on("SIGUSR2",()=>{
  assert.equal(connections.size,2);
  for(const [client,upstream] of connections) {
    connections.delete(client);
    client.unpipe(upstream);
    upstream.unpipe(client);
    upstream.resume();
    client.destroy();
    setTimeout(()=>upstream.destroy(),3400);
  }
  console.log("Held old authority sockets");
});
server.on("upgrade", async (req, client, head) => {
  client.on("error",()=>client.destroy());
  const clean = await check(new Request("https://localhost"+req.url, {headers:req.headers}));
  if (clean instanceof Response) {
    console.log("Denied before authority",clean.status);
    client.end("HTTP/1.1 "+clean.status+" Denied\r\nConnection: close\r\n\r\n");
    return;
  }
  const bridge = process.argv[4]==="--local-bridge";
  const upstream = (bridge?net.connect:tls.connect)(bridge?{host:"127.0.0.1",port:24880}:{host:"127.0.0.1",port:24781,servername:"localhost",ca:cert},()=>{
    let msg = "GET / HTTP/1.1\r\nHost: localhost:24781\r\n";
    for (const [k,v] of clean.headers) msg+=k+": "+v+"\r\n";
    upstream.write(msg+"\r\n");
    if (head.length) upstream.write(head);
    connections.set(client,upstream);
    upstream.pipe(client).pipe(upstream);
    console.log("Admitted to single authority");
  });
  upstream.on("error",()=>client.destroy());
  client.on("close",()=>{if(connections.delete(client) || upstream.connecting) upstream.destroy();});
  upstream.on("close",()=>client.destroy());
});
server.listen(24782,"127.0.0.1",()=>console.log("Gateway ready"));
