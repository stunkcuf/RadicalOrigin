export const pack=Object.freeze({"build":3180,"bytes":4854792,"sha256":"14190a71563dd16a9112a79569e153fda44af22a22ee1dfd9df2b1d754127485","chunkBytes":65536});
export const native=Object.freeze({"build":3180,"bytes":4854804,"sha256":"14cd880403064069256a03a053c3c4cf509fec202dd823c09da14d5b094ce3d1","executableSha256":"867f0c2452a4f09d162ee53306b4c47e62cd24242441a0f4d363d8036cf05745","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
