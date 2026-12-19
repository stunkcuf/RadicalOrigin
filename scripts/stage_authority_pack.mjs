// Local preparation only. No credentials, uploads, or live state access.
import {readFileSync,writeFileSync,mkdirSync} from "node:fs";
import {createHash} from "node:crypto";
import {join} from "node:path";
import {pack,native,part,partCount} from "../hosting/cloudflare/build.mjs";
import {validateAuthority,validateNative,validatedRelease} from "./release_identity.mjs";
validateAuthority(validatedRelease(),pack);
const [input,output]=process.argv.slice(2);
if(!input || !output) throw Error("Usage: node scripts/stage_authority_pack.mjs PACK NEW_DIRECTORY");
const data=readFileSync(input);
const sha=b=>createHash("sha256").update(b).digest("hex");
validateNative(validatedRelease(),native,data);
const channel=JSON.parse(readFileSync(new URL("../updates/windows/channel.json",import.meta.url)));
if(channel.build!==pack.build || channel.bytes!==pack.bytes || channel.sha256!==pack.sha256)
  throw Error("Client and authority pins differ");
mkdirSync(output,{mode:0o700}); // Refuse existing directory.
const parts=[];
for(let i=0;i<partCount;i++) {
  const item=part(i),chunk=data.subarray(i*native.chunkBytes,i*native.chunkBytes+item.bytes);
  writeFileSync(join(output,item.key),chunk,{flag:"wx",mode:0o600});
  parts.push({...item,sha256:sha(chunk)});
}
writeFileSync(join(output,"manifest.json"),JSON.stringify({...native,parts},null,2)+"\n",{flag:"wx",mode:0o600});
console.log("Prepared",pack.build,parts.length,"immutable parts,",data.length,"bytes; no upload");
