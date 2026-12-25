export const pack=Object.freeze({"build":3211,"bytes":4970248,"sha256":"229abfcba55b2a05ba44ce798f695aaf5b1c315d8ecaff2620d1dd625deedcb5","chunkBytes":65536});
export const native=Object.freeze({"build":3211,"bytes":4970260,"sha256":"cc8b9580e4ed5a1a661b886867bd6bb7f476e5dfa348898d4a0811865381762c","executableSha256":"5441d5136e5013a7f9858703690f2ee84603f87c9384f270df7a5fea6c0cb250","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
