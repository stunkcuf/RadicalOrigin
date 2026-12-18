import {DurableObject,WorkerEntrypoint} from "cloudflare:workers";
import {admit} from "./admission.mjs";
import {advance,boot,seed} from "./state.mjs";
import source from "./host.txt";

const closed = () => new Response(null,{status:503});
function open(env) {
  const ms=Number(env.TEST_END)-Date.now();
  return ms>0 && ms<=86400000 && env.LOCAL_CERT && env.LOCAL_KEY;
}
export default {
  async fetch(request,env) {
    if (!open(env)) return closed();
    try { return await admit(request,env); } catch { return closed(); }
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
    if(request.method==="GET" && url.pathname==="/state")
      return Response.json(await realm.restore(generation));
    if(request.method==="POST" && url.pathname==="/commit")
      return Response.json(await realm.commit(generation,await request.json()));
    return closed();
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
      return {seq:next.seq,created:Object.keys(next.files).filter(k=>!Object.hasOwn(prior.files,k))};
    });
    await this.ctx.storage.sync();
    return result;
  }
  async alarm() {
    if(this.ctx.container.running) await this.ctx.container.destroy();
  }
  async fetch(request) {
    if(!open(this.env) || request.headers.get("Upgrade")?.toLowerCase()!=="websocket") return closed();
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
        }
        await tx.put("realm",boot(record,generation));
      });
      await this.ctx.storage.setAlarm(Number(TEST_END));
      await c.interceptOutboundHttp("vault.internal",this.ctx.exports.Vault({props:{generation}}));
      c.start({image:"cloudflare/debian-trixie",instance:"basic",enableInternet:false,
        env:{TEST_END,LOCAL_CERT,LOCAL_KEY},entrypoint:["node","--input-type=module","-e",source]});
    });
    const port=c.getTcpPort(8080);
    for(let n=0;n<80 && c.running;n++) {
      const ready=await port.fetch("http://container/ready").catch(()=>null);
      if(ready?.ok) return port.fetch(new Request("http://container/",request));
      await new Promise(resolve=>setTimeout(resolve,250));
    }
    return closed();
  }
}
