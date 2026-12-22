// Possession of a group invite authorizes enrollment only. Bind each
// installation to a different pre-authorized hero in a single transaction.
const digest=async s=>Array.from(new Uint8Array(await crypto.subtle.digest("SHA-256",
  new TextEncoder().encode(s))),n=>n.toString(16).padStart(2,"0")).join("");
const valid=x=>typeof x==="string" && /^[0-9a-f]{64}$/.test(x);

export async function join(request,env) {
  const url=new URL(request.url);
  if(request.method!=="POST" || url.protocol!=="https:" || url.pathname!=="/join" ||
     url.search || request.headers.has("Origin") || Number(request.headers.get("content-length"))!==0)
    return new Response(null,{status:404});
  const secret=/^Bearer ([a-f0-9]{64})$/.exec(request.headers.get("Authorization")??"")?.[1];
  const device=request.headers.get("X-Eldryth-Install");
  if(!valid(secret) || !valid(device) || await digest(secret)!==env.LAUNCH_HASH)
    return new Response(null,{status:403});
  const key=await env.ELDRYTH.getByName("eldryth").enroll(await digest(device));
  if(!key) return new Response(null,{status:409});
  return new Response(key,{headers:{"Cache-Control":"no-store","Content-Type":"text/plain"}});
}

export async function assign(storage,env,device) {
  const pool=JSON.parse(env.INSTALL_POOL);
  if(!valid(device) || !Array.isArray(pool) || !pool.length || pool.length>8 ||
     !pool.every(valid) || new Set(pool).size!==pool.length) throw Error("Invalid pool");
  const policy=await Promise.all(pool.map(digest));
  const tickets=await Promise.all(pool.map(async k=>digest(await digest("Eldryth/Gateway/1/"+k))));
  if(JSON.stringify(tickets)!==JSON.stringify(JSON.parse(env.ELDRYTH_GATE_HASHES)))
    throw Error("Gate mismatch");
  return storage.transaction(async tx=>{
    const realm=await tx.get("realm");
    if(!realm || JSON.stringify(realm.policy)!==JSON.stringify(policy)) throw Error("Policy mismatch");
    const seats=await tx.get("seats");
    if(!Array.isArray(seats) || !seats.every(valid) || new Set(seats).size!==seats.length ||
       seats.length>pool.length) throw Error("Missing assignments");
    const index=seats.indexOf(device);
    if(index>=0) return pool[index];
    if(seats.length===pool.length) return null;
    await tx.put("seats",[...seats,device]);
    return pool[seats.length];
  });
}

