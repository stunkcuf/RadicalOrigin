// Pre-upgrade checkpoint, private bucket only. No public backup/restore route.
import {boot} from "./state.mjs";
import {pack} from "./build.mjs";

export function checkSeats(record,seats) {
  if(!Array.isArray(seats) || seats.length>record.policy.length ||
     new Set(seats).size!==seats.length ||
     !seats.every(x=>typeof x==="string" && /^[a-f0-9]{64}$/.test(x)))
    throw Error("Missing assignments");
}

const MAX=100000;
const digest=async bytes=>Array.from(new Uint8Array(await crypto.subtle.digest("SHA-256",bytes)),
  n=>n.toString(16).padStart(2,"0")).join("");

export async function archiveCheckpoint(bucket,checkpoint) {
  const {record,seats,time}=checkpoint;
  boot(record,"validation");
  checkSeats(record,seats);
  if(!Number.isSafeInteger(time) || time<=0) throw Error("Invalid checkpoint date");
  const bytes=new TextEncoder().encode(JSON.stringify(checkpoint));
  if(bytes.length>MAX) throw Error("Checkpoint too large");
  const hash=await digest(bytes);
  const key="private/checkpoint/"+pack.sha256+"/"+hash+".json";
  // Conditional create prevents a repeat boot replacing a stored snapshot.
  // No copy of certificates, invite, or ordered login secret is included.
  let stored=await bucket.get(key);
  if(!stored) {
    await bucket.put(key,bytes,{onlyIf:new Headers({"If-None-Match":"*"}),httpMetadata:{contentType:"application/json"}});
    stored=await bucket.get(key);
  }
  if(!stored || stored.size!==bytes.length ||
     await digest(new Uint8Array(await stored.arrayBuffer()))!==hash)
    throw Error("Pre-upgrade archive verification failed");
  return {key,sha256:hash,bytes:bytes.length};
}

