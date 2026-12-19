import {DurableObject,WorkerEntrypoint} from "cloudflare:workers";
import {admit} from "./admission.mjs";
import {advance,boot,seed} from "./state.mjs";
import {assign,join} from "./entry.mjs";
import source from "./host.txt";
import {pack,native,part,partCount,checkpointKey} from "./build.mjs";
import {archiveCheckpoint,checkSeats} from "./checkpoint.mjs";

const closed = () => new Response(null,{status:503});
function open(env) {
  const ms=Number(env.TEST_END)-Date.now();
  return ms>0 && ms<=86400000 && env.LOCAL_CERT && env.LOCAL_KEY;
}
export default {
  async fetch(request,env) {
    if (!open(env)) return closed();
    try {
      const path=new URL(request.url).pathname;
      if(path==="/join") return await join(request,env);
      if(path==="/health" && request.method==="GET") {
        const obj=env.ELDRYTH.getByName("eldryth");
        const ready=Number(env.PROBE_END)>Date.now()?await obj.launchCheck():await obj.ready();
        return new Response(ready?"ready":"idle",{headers:{"Cache-Control":"no-store"}});
      }
      return await admit(request,env);
    } catch { return closed(); }
  },
  async scheduled(_event,env) {
    if(!open(env) || !(Number(env.PROBE_END)>Date.now())) return;
    const key="launch-check-303.json";
    if(await env.BUILDS.head(key)) return;
    let ready=false;
    try { ready=await env.ELDRYTH.getByName("eldryth").launchCheck(); } catch {}
    await env.BUILDS.put(key,JSON.stringify({ready,time:Date.now()}));
  }
};

// Only available to the container through the private HTTP intercept.
export class Vault extends WorkerEntrypoint {
  async fetch(request) {
    if (!open(this.env)) return closed();
    const url=new URL(request.url);
    if(url.origin!=="http://vault.internal") return closed();
    const {generation}=this.ctx.props;
    const realm=this.env.ELDRYTH.getByName("eldryth");
    if(request.method==="GET" && url.pathname==="/binary") {
      let i=0;
      const bucket=this.env.BUILDS;
      return new Response(new ReadableStream({
        async pull(controller) {
          const parts=await Promise.all(Array.from({length:Math.min(4,51-i)},async()=>{
            const n=i++;
            const part=await bucket.get("boot-3b33a7a02f85d820-720000-"+n);
            if (!part || part.size!==(n===50?461661:720000)) throw Error("Missing build");
            return new Uint8Array(await part.arrayBuffer());
          }));
          for(const b of parts) controller.enqueue(b);
          if(i===51) controller.close();
        }
      }));
    }
    if(request.method==="GET" && url.pathname==="/game") {
      // Only the immutable digest in build.mjs selects content.
      let i=0;
      const bucket=this.env.BUILDS;
      return new Response(new ReadableStream({
        async pull(controller) {
          const {key,bytes}=part(i++);
          const chunk=await bucket.get(key);
          if(!chunk || chunk.size!==bytes) throw Error("Missing game pack");
          controller.enqueue(new Uint8Array(await chunk.arrayBuffer()));
          if(i===partCount) controller.close();
        }
      }),{headers:{"Content-Length":String(native.bytes)}});
    }
    if(request.method==="GET" && url.pathname==="/state")
      return Response.json(await realm.restore(generation));
    if(request.method==="POST" && url.pathname==="/commit")
      return Response.json(await realm.commit(generation,await request.json()));
    return false;
  }
}

export class Eldryth extends DurableObject {
  async restore(generation) {
    const record=await this.ctx.storage.get("realm");
    if(!record || record.generation!==generation) throw Error("Stale authority");
    return {files:record.files,policy:record.policy};
  }
  async commit(generation,msg) {
    const result=await this.ctx.storage.transaction(async tx=>{
      const prior=await tx.get("realm");
      const next=advance(prior,generation,msg);
      await tx.put("realm",next);
      return {seq:next.seq,
        created:Object.keys(next.files).filter(k=>!Object.hasOwn(prior.files,k)),
        deleted:Object.keys(prior.files).filter(k=>!Object.hasOwn(next.files,k))};
    });
    await this.ctx.storage.sync();
    return result;
  }
  // Only successful enrollment and upgrades arm the session watchdog.
  // Keep a short grace period for hero selection and transport recovery.
  async watchSession() {
    const now=Date.now(), end=Number(this.env.TEST_END);
    await this.ctx.storage.transaction(async tx=>{
      const until=await tx.get("warmUntil")??0;
      await tx.put("warmUntil",Math.min(end,Math.max(until,now+90000)));
      const due=await tx.getAlarm();
      await tx.setAlarm(Math.min(end,now+10000,due??Infinity));
    });
  }
  async alarm() {
    if(!open(this.env)) {
      if(this.ctx.container.running) await this.ctx.container.destroy();
      return;
    }
    const c=this.ctx.container, store=this.ctx.storage;
    const until=await store.get("warmUntil")??0;
    let playing=false;
    if(c.running) {
      const response=await c.getTcpPort(8080).fetch("http://container/ready").catch(()=>null);
      playing=response?.ok && response.headers.get("X-Eldryth-Active")==="1";
    } else if(until>Date.now()) {
      // A failed recovery cannot extend its own lease. Only an actual player
      // connection can renew it. Retain one timestamp, never identity data.
      await store.put("lastRecovery",Date.now());
      await this.warm();
    }
    await store.transaction(async tx=>{
      // An upgrade may have completed while the health request was in flight.
      const now=Date.now(), end=Number(this.env.TEST_END);
      let next=await tx.get("warmUntil")??0;
      if(playing && next<now+60000) {
        next=Math.min(end,now+90000);
        await tx.put("warmUntil",next);
      }
      await tx.setAlarm(next>now?Math.min(end,now+10000):end);
    });
  }
  // One bounded startup per rollout. No access to a player, game socket or
  // world data is granted by this readiness check.
  async launchCheck() {
    if(!(Number(this.env.PROBE_END)>Date.now())) return this.ready();
    const start=await this.ctx.storage.transaction(async tx=>{
      if(await tx.get("probe")===this.env.PROBE_END) return false;
      await tx.put("probe",this.env.PROBE_END);
      return true;
    });
    if(!start) return this.ready();
    await this.ctx.storage.put("warmUntil",Date.now()+600000);
    const ready=await this.warm();
    await this.ctx.storage.setAlarm(Math.min(Number(this.env.TEST_END),Date.now()+15000));
    // Exercise the internal WebSocket path once without claiming a seat or
    // sending a player identity. Keep details in the private staging bucket.
    let switched=false,status=0,denied=0;
    if(ready) {
      try {
        const request=token=>new Request("https://eldryth.internal/",{headers:{
          Upgrade:"websocket",Authorization:"Bearer "+token}});
        const env={ELDRYTH_GATE_HASHES:this.env.ELDRYTH_GATE_HASHES,ELDRYTH:{getByName:()=>this}};
        denied=(await admit(request("0".repeat(64)),env)).status;
        const login=JSON.parse(this.env.INSTALL_POOL)[0];
        const bytes=await crypto.subtle.digest("SHA-256",new TextEncoder().encode("Eldryth/Gateway/1/"+login));
        const probe=await admit(request(Array.from(new Uint8Array(bytes),n=>n.toString(16).padStart(2,"0")).join("")),env);
        status=probe.status;
        if(probe.status===101 && probe.webSocket) {
          probe.webSocket.accept();
          probe.webSocket.close(1000,"Probe complete");
          switched=true;
        }
      } catch { switched=false; }
    }
    const record=await this.ctx.storage.get("realm");
    await this.env.BUILDS.put("bridge-check-"+this.env.PROBE_END+".json",
      JSON.stringify({ready,switched,status,denied,checkpoint:record?.seq>=1,time:Date.now()}));
    return ready;
  }
  async ready() {
    if(!this.ctx.container.running) return false;
    const response=await this.ctx.container.getTcpPort(8080).fetch("http://container/ready").catch(()=>null);
    return response?.ok===true;
  }
  async enroll(device) {
    if(!await this.warm()) throw Error("Realm unavailable");
    const key=await assign(this.ctx.storage,this.env,device);
    if(key) await this.watchSession();
    return key;
  }
  async fetch(request) {
    if(request.headers.get("Upgrade")?.toLowerCase()!=="websocket" || !await this.warm()) return closed();
    // The runtime negotiates a fresh upgrade. A forwarded client handshake
    // key would no longer match the independently generated upstream key.
    const response=await this.ctx.container.getTcpPort(8080).fetch(new Request("http://container/",{headers:{Upgrade:"websocket"}}));
    if(response.status===101 && response.webSocket) await this.watchSession();
    return response;
  }
  async warm() {
    if(!open(this.env) || native.build!==pack.build) return false;
    const c=this.ctx.container;
    // Only serialize startup. A running container must be able to call the
    // restore and checkpoint methods while its first client waits for a port.
    await this.ctx.blockConcurrencyWhile(async()=>{
      if(c.running) return;
      const generation=crypto.randomUUID();
      const {TEST_END,LOCAL_CERT,LOCAL_KEY,INITIAL_POLICY}=this.env;
      await this.ctx.storage.transaction(async tx=>{
        let record=await tx.get("realm");
        if(!record) {
          if(!INITIAL_POLICY || await tx.get("initialized")) throw Error("No seed");
          record=seed(JSON.parse(INITIAL_POLICY));
          await tx.put("initialized",true);
          await tx.put("seats",[]);
        }
        const next=boot(record,generation); // Validate before any change.
        const seats=await tx.get("seats");
        checkSeats(record,seats);
        // Store once, atomically with fencing the previous writer. Never
        // restore automatically: later acknowledged progress must not rewind.
        if(await tx.get(checkpointKey)===undefined)
          await tx.put(checkpointKey,{record,seats,time:Date.now()});
        await tx.put("realm",next);
      });
      // A verified second storage copy is mandatory before starting upgraded
      // code. A failed archive never falls back to a new world or old backup.
      const checkpoint=await this.ctx.storage.get(checkpointKey);
      await archiveCheckpoint(this.env.BUILDS,checkpoint);
      const warmUntil=await this.ctx.storage.get("warmUntil");
      await this.ctx.storage.setAlarm(warmUntil>Date.now()?Math.min(Number(TEST_END),Date.now()+15000):Number(TEST_END));
      await c.interceptOutboundHttp("vault.internal",this.ctx.exports.Vault({props:{generation}}));
      c.start({image:"cloudflare/debian-trixie",instance:"basic",enableInternet:false,
        env:{TEST_END,LOCAL_CERT,LOCAL_KEY,GAME_PACK_SHA256:native.sha256,GAME_PACK_BYTES:String(native.bytes),NATIVE_SHA256:native.executableSha256},entrypoint:["node","--input-type=module","-e",source]});
    });
    for(let n=0;n<140;n++) {
      if(await this.ready()) return true;
      await new Promise(resolve=>setTimeout(resolve,250));
    }
    return false;
  }
}
