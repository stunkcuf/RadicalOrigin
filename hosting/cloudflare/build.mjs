export const pack=Object.freeze({"build":3236,"bytes":5056424,"sha256":"a64a8602662df300ec2b17c62a0018ff68521f1eb53bbfff4184bbfb5b89028a","chunkBytes":65536});
export const native=Object.freeze({"build":3236,"bytes":5056436,"sha256":"964bfefcdaa339f8d4d21498e23838ad748e3932b96e909c703638c5ea81ac2a","executableSha256":"2ff6b37a0c12bc3634659f40e111711ce7d5dacf22ddf1fe9d6d9d09f3db92c3","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
