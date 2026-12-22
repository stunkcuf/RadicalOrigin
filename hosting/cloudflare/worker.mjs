import {DurableObject,WorkerEntrypoint} from "cloudflare:workers";
import {admit} from "./admission.mjs";
import {advance,boot} from "./state.mjs";
import {assign,join} from "./entry.mjs";
import source from "./host.txt";
import {pack,native,part,partCount,checkpointKey} from "./build.mjs";
import {archiveCheckpoint,checkSeats} from "./checkpoint.mjs";

const closed = () => new Response(null,{status:503});
// Persistent private realm. Never expire access because of an idle or test deadline.
const KEEPALIVE_MS=60_000, INACTIVITY_MS=6*60*60*1000;
function open(env) {
  return Boolean(env.LOCAL_CERT && env.LOCAL_KEY);
}
// Stream one immutable game revision to existing invited installations.
// Never expose object names or invite material in the URL.
// The former native pack was also an authenticated historical client download.
const legacyAuthorityPack=Object.freeze({"build":3142,"bytes":144024364,"sha256":"611ca5f04d3a6dd6fd5396a706f471f70d60ecf79946674ca4a52f72d8f732d4","chunkBytes":720000});
const fieldPack=Object.freeze({"build":3139,"bytes":82105100,"sha256":"cdb188e869effd19641b96eef7002d660ee2c288b23dbc5abc7f7fbb00936bf4","chunkBytes":720000});
const trailsBase=Object.freeze({"build":3138,"bytes":143991700,"sha256":"b26e3969487d296906089040d2222b1ec270b9b56fb34d2f5e5e3c48c9219cc3","chunkBytes":720000});
const encountersPack=Object.freeze({"build":3141,"bytes":144970692,"sha256":"0a9b40d61b0e8715c5a751e3cc6607c33ea3d7ed7ed649a136009bc30ad53f64","chunkBytes":720000});
const settlementsPack=Object.freeze({"build":3142,"bytes":24722152,"sha256":"4f71fd42de4c1b69ec4c592f9a0da1083159e808fa0cdd18a1e0bb11d5f45e98","chunkBytes":720000});
const travelPack=Object.freeze({"build":3138,"bytes":52369928,"sha256":"c52d010a65d319ed3042c89a339fe423eb05e2269a400243ae1e510ba827baf8","chunkBytes":720000});
const stonePack=Object.freeze({"build":3136,"bytes":143958972,"sha256":"e861d447fd4acaf7138348302ef84726235e233d891a25ae7491d8150ae57422","chunkBytes":720000});
const characterPack=Object.freeze({"build":3137,"bytes":97020536,"sha256":"3327b095afc934ee88816a8f7b9a508bd91d4c31af633676f66a964f43b5ea70","chunkBytes":720000});
const accordPack=Object.freeze({"build":3133,"bytes":137803616,"sha256":"6845e5356b34c2644cadc440a5ef7d3ac2ad2d44741bf1e5b8a119566828035b","chunkBytes":720000});
const previousPack=Object.freeze({build:3128,bytes:124928424,sha256:"0410a1920400f3436cbb0e69692ba0593b96bad4664688bb0548ab58347b55a7",chunkBytes:720000});
function contentStream(bucket,authority=false,source=pack) {
  const count=Math.ceil(source.bytes/source.chunkBytes);
  let i=0;
  return new ReadableStream({
    async pull(controller) {
      if(i===count) {
        if(authority) {
          const footer=new Uint8Array(12);
          new DataView(footer.buffer).setBigUint64(0,BigInt(source.bytes),true);
          footer.set([71,68,80,67],8);
          controller.enqueue(footer);
        }
        controller.close();
        return;
      }
      const n=i++;
      const key="client-pack-"+source.sha256+"-"+n;
      const bytes=Math.min(source.chunkBytes,source.bytes-n*source.chunkBytes);
      const chunk=await bucket.get(key);
      if(!chunk || chunk.size!==bytes) throw Error("Missing immutable game part");
      controller.enqueue(new Uint8Array(await chunk.arrayBuffer()));
      if(i===count && !authority) controller.close();
    }
  });
}
const audioPatch=Object.freeze({build:3129,bytes:12895032,sha256:"905aee904b98be51b166ddf132540846a7aa4cf9e8a2a35069f9f5ccab4d84d3",chunkBytes:720000});
function patchStream(bucket) {
  let offset=0,n=0;
  return new ReadableStream({
    async pull(controller) {
      const bytes=Math.min(audioPatch.chunkBytes,audioPatch.bytes-offset);
      const object=await bucket.get("client-patch-"+audioPatch.sha256+"-"+n++);
      if(!object || object.size!==bytes)throw Error("Missing immutable audio patch part");
      const data=new Uint8Array(await object.arrayBuffer());
      if(data.byteLength!==bytes)throw Error("Wrong immutable audio patch length");
      controller.enqueue(data);
      offset+=data.byteLength;
      if(offset===audioPatch.bytes)controller.close();
    }
  });
}
async function client(request,env) {
  const url=new URL(request.url);
  const wantsBase=url.pathname==="/test-client/"+legacyAuthorityPack.sha256;
  const wantsField=url.pathname==="/test-client/"+fieldPack.sha256;
  const wantsTrailsBase=url.pathname==="/test-client/"+trailsBase.sha256;
  const wantsEncounters=url.pathname==="/test-client/"+encountersPack.sha256;
  const wantsSettlements=url.pathname==="/test-client/"+settlementsPack.sha256;
  const wantsTravel=url.pathname==="/test-client/"+travelPack.sha256;
  const wantsStone=url.pathname==="/test-client/"+stonePack.sha256;
  const wantsPlayers=url.pathname==="/test-client/"+characterPack.sha256;
  const wantsAccord=url.pathname==="/test-client/"+accordPack.sha256;
  const wantsPrevious=url.pathname==="/test-client/"+previousPack.sha256;
  const wantsPatch=url.pathname==="/test-client/"+audioPatch.sha256;
  if(request.method!=="GET" || url.protocol!=="https:" || url.search ||
    (!wantsBase && !wantsField && !wantsTrailsBase && !wantsEncounters && !wantsSettlements && !wantsTravel && !wantsStone && !wantsPlayers && !wantsAccord && !wantsPrevious && !wantsPatch) || request.headers.has("Origin"))
    return new Response(null,{status:404});
  const invite=/^Bearer ([a-f0-9]{64})$/.exec(request.headers.get("Authorization")??"")?.[1];
  if(!invite) return new Response(null,{status:403});
  const digest=Array.from(new Uint8Array(await crypto.subtle.digest("SHA-256",new TextEncoder().encode(invite))),n=>n.toString(16).padStart(2,"0")).join("");
  if(digest!==env.LAUNCH_HASH) return new Response(null,{status:403});
  return new Response(wantsBase?contentStream(env.BUILDS,false,legacyAuthorityPack):wantsField?contentStream(env.BUILDS,false,fieldPack):wantsTrailsBase?contentStream(env.BUILDS,false,trailsBase):wantsEncounters?contentStream(env.BUILDS,false,encountersPack):wantsSettlements?contentStream(env.BUILDS,false,settlementsPack):wantsTravel?contentStream(env.BUILDS,false,travelPack):wantsStone?contentStream(env.BUILDS,false,stonePack):wantsPlayers?contentStream(env.BUILDS,false,characterPack):wantsAccord?contentStream(env.BUILDS,false,accordPack):wantsPrevious?contentStream(env.BUILDS,false,previousPack):patchStream(env.BUILDS),{headers:{"Content-Type":"application/octet-stream","Content-Length":String(wantsBase?legacyAuthorityPack.bytes:wantsField?fieldPack.bytes:wantsTrailsBase?trailsBase.bytes:wantsEncounters?encountersPack.bytes:wantsSettlements?settlementsPack.bytes:wantsTravel?travelPack.bytes:wantsStone?stonePack.bytes:wantsPlayers?characterPack.bytes:wantsAccord?accordPack.bytes:wantsPrevious?previousPack.bytes:audioPatch.bytes),"Cache-Control":"private, no-store","X-Content-Type-Options":"nosniff"}});
}
export default {
  async fetch(request,env) {
    if (!open(env)) return closed();
    try {
      const path=new URL(request.url).pathname;
      if(path==="/join") return await join(request,env);
      if(path.startsWith("/test-client/")) return await client(request,env);
      if(path==="/health" && request.method==="GET") {
        const obj=env.ELDRYTH.getByName("eldryth");
        const ready=await obj.ready();
        return new Response(ready?"ready":"offline",{status:ready?200:503,headers:{"Cache-Control":"no-store"}});
      }
      return await admit(request,env);
    } catch { return closed(); }
  },
  async scheduled(_event,env) {
    if(!open(env)) return;
    // Cron is an independent alarm backstop and cold boot trigger.
    await env.ELDRYTH.getByName("eldryth").maintain();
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
      return new Response(contentStream(this.env.BUILDS,true),{headers:{"Content-Length":String(native.bytes)}});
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
  constructor(ctx,env) {
    super(ctx,env);
    this.admitting=0;
    this.draining=false;
    // A DO restart loses its inactivity configuration, not its saved realm.
    if(ctx.container?.running) {
      void ctx.blockConcurrencyWhile(()=>ctx.container.setInactivityTimeout(INACTIVITY_MS));
    }
  }
  async watchSession() {
    const next=Date.now()+KEEPALIVE_MS;
    await this.ctx.storage.transaction(async tx=>{
      const due=await tx.getAlarm();
      if(due===null || due===undefined || due>next) await tx.setAlarm(next);
    });
  }
  async recordHealth(status) {
    const store=this.ctx.storage, previous=await store.get("realm-host-health");
    if(previous?.status===status) return;
    const time=Date.now(), next={status,time};
    await store.put("realm-host-health",next);
    if(status==="stopped" || status==="unhealthy" || status==="startup-failed") {
      const incident={...next,previous:previous?.status??"unobserved"};
      await store.put("realm-host-last-incident",incident);
      console.error("ELDRYTH_HOST_INCIDENT",JSON.stringify(incident));
    } else {
      console.log("ELDRYTH_HOST_STATUS",JSON.stringify(next));
    }
  }
  // An operator can stage a short-lived, target-specific authorization in the
  // existing private bucket. Never stop simply because the realm is empty.
  async promoteIfIdle() {
    if(this.draining || this.admitting || !this.ctx.container.running) return;
    const marker=await this.env.BUILDS.get("private/ops/realm-promotion.json");
    if(!marker) return;
    const intent=await marker.json();
    if(intent.target!==native.executableSha256 || !Number.isSafeInteger(intent.expires) ||
      intent.expires<=Date.now() || intent.expires>Date.now()+900000) return;
    if(this.draining || this.admitting || !this.ctx.container.running) return;
    this.draining=true; // Acquire synchronously before awaiting the probe.
    try {
      let status=await this.probe();
      if(status.occupied!==false || status.native===native.executableSha256) return;
      // Protect all acknowledged data before requesting the one-time restart.
      const checkpoint=await this.ctx.storage.transaction(async tx=>{
        const record=await tx.get("realm"),seats=await tx.get("seats");
        if(!record) throw Error("Existing realm missing");
        return {record,seats,time:Date.now()};
      });
      await archiveCheckpoint(this.env.BUILDS,checkpoint);
      status=await this.probe();
      if(status.occupied!==false || status.native===native.executableSha256 ||
        intent.expires<=Date.now() || !this.ctx.container.running) return;
      this.ctx.container.signal(15);
      for(let i=0;i<100 && this.ctx.container.running;i++)
        await new Promise(resolve=>setTimeout(resolve,200));
      // No forced kill. If the signal did not stop the process, leave it running.
      if(!this.ctx.container.running) await this.warm();
    } finally {this.draining=false;}
  }
  async maintain() {
    if(!open(this.env)) return false;
    // Schedule before attempting work, including failures. Never destroy an
    // idle or unresponsive container; only restart a stopped instance.
    await this.ctx.storage.setAlarm(Date.now()+KEEPALIVE_MS);
    try {
      const c=this.ctx.container;
      if(this.draining) return false;
      if(c.running) await this.promoteIfIdle();
      if(this.draining) return false;
      if(!c.running) {
        await this.recordHealth("stopped");
        if(!await this.warm()) {
          await this.recordHealth("startup-failed");
          await this.publishOccupancy({ready:false,occupied:null});
          return false;
        }
      } else {
        await c.setInactivityTimeout(INACTIVITY_MS);
      }
      const status=await this.probe();
      await this.recordHealth(status.ready?"ready":"unhealthy");
      await this.publishOccupancy(status);
      return status.ready;
    } catch {
      await this.recordHealth("startup-failed");
      await this.publishOccupancy({ready:false,occupied:null});
      return false;
    }
  }
  async alarm() {
    return this.maintain();
  }
  async probe() {
    if(!this.ctx.container.running) return {ready:false,occupied:null,native:null};
    const response=await this.ctx.container.getTcpPort(8080).fetch("http://container/ready",{signal:AbortSignal.timeout(3000)}).catch(()=>null);
    const ready=response?.ok===true;
    // Missing/invalid header means UNKNOWN, never assume a realm is empty.
    const active=response?.headers.get("X-Eldryth-Active");
    const occupied=ready && (active==="0" || active==="1")?active==="1":null;
    const reported=response?.headers.get("X-Eldryth-Native");
    const native=ready && /^[a-f0-9]{64}$/.test(reported??"")?reported:null;
    await response?.body?.cancel().catch(()=>{});
    return {ready,occupied,native};
  }
  async publishOccupancy(status) {
    // Operator-only coarse state; no identities, counts, IPs, or save data.
    // A stale snapshot is not a maintenance lock or permission to stop.
    // Failure to write an observation must not interrupt the realm.
    const report={time:Date.now(),build:status.native===native.executableSha256?native.build:null,ready:status.ready,occupied:status.occupied};
    try {
      await this.env.BUILDS.put("private/ops/realm-occupancy.json",JSON.stringify(report),{httpMetadata:{contentType:"application/json"}});
    } catch {
      console.warn("ELDRYTH_OCCUPANCY_OBSERVATION_FAILED");
    }
  }
  async ready() {return (await this.probe()).ready;}
  async enroll(device) {
    if(this.draining) throw Error("Realm maintenance");
    this.admitting++;
    try {
      if(!await this.warm()) throw Error("Realm unavailable");
      const key=await assign(this.ctx.storage,this.env,device);
      if(key) await this.watchSession();
      return key;
    } finally {this.admitting--;}
  }
  async fetch(request) {
    if(this.draining || request.headers.get("Upgrade")?.toLowerCase()!=="websocket") return closed();
    this.admitting++;
    try {
      if(!await this.warm()) return closed();
    // The runtime negotiates a fresh upgrade. A forwarded client handshake
    // key would no longer match the independently generated upstream key.
    const response=await this.ctx.container.getTcpPort(8080).fetch(new Request("http://container/",{headers:{Upgrade:"websocket"}}));
    if(response.status===101 && response.webSocket) await this.watchSession();
      return response;
    } finally {this.admitting--;}
  }
  async warm() {
    if(!open(this.env) || native.build!==pack.build) return false;
    const c=this.ctx.container;
    // Only serialize startup. A running container must be able to call the
    // restore and checkpoint methods while its first client waits for a port.
    await this.ctx.blockConcurrencyWhile(async()=>{
      if(c.running) {
        await c.setInactivityTimeout(INACTIVITY_MS);
        return;
      }
      await this.recordHealth("stopped");
      const generation=crypto.randomUUID();
      const {LOCAL_CERT,LOCAL_KEY}=this.env;
      await this.ctx.storage.transaction(async tx=>{
        const record=await tx.get("realm");
        // Production must never silently create a new world if state is missing.
        if(!record) throw Error("Existing realm missing");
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
      await this.ctx.storage.setAlarm(Date.now()+KEEPALIVE_MS);
      await c.interceptOutboundHttp("vault.internal",this.ctx.exports.Vault({props:{generation}}));
      c.start({image:"cloudflare/debian-trixie",instance:"basic",enableInternet:false,
        env:{LOCAL_CERT,LOCAL_KEY,GAME_PACK_SHA256:native.sha256,GAME_PACK_BYTES:String(native.bytes),NATIVE_SHA256:native.executableSha256},entrypoint:["node","--input-type=module","-e",source]});
      await c.setInactivityTimeout(INACTIVITY_MS);
    });
    for(let n=0;n<140;n++) {
      if(await this.ready()) return true;
      await new Promise(resolve=>setTimeout(resolve,250));
    }
    return false;
  }
}

