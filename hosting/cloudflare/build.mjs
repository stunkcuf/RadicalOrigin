export const pack=Object.freeze({"build":3167,"bytes":4809320,"sha256":"71773827bdf139b564da96065efedaaeb2f7015894400222a03529718530b357","chunkBytes":65536});
export const native=Object.freeze({"build":3167,"bytes":4809332,"sha256":"19ac784493f474a1f049c0e6f37ac29ec56f4fd4df0628fbbf15d2ee40b88e2a","executableSha256":"2f74b1a801160f1aa675dc6a1611e188e5deff17492a7214ab6032b71529ea2b","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
