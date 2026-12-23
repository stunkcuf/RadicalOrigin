export const pack=Object.freeze({"build":3178,"bytes":4848840,"sha256":"05540e0788d8bf2ecb65ef2ebc9f5502311e3be5f974cf524e53cddb23411190","chunkBytes":65536});
export const native=Object.freeze({"build":3178,"bytes":4848852,"sha256":"1119badd674f1c6377ed782323a6b044ec469a1a75fad51deb23a830e364eada","executableSha256":"3a34c6bcd37b3ecb08c3bc5d1268b2bdf3786c2424feb9fc4c279c58351f1769","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
