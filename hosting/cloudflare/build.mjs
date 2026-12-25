export const pack=Object.freeze({"build":3223,"bytes":5009928,"sha256":"64971223f9a86dedd1033baf738594e1c9935ac5723a2c0ac39c4054a0eb3446","chunkBytes":65536});
export const native=Object.freeze({"build":3223,"bytes":5009940,"sha256":"adf8f2929cf7f8fb2e8301deb2516f64a9c422623ee68ae8633862ac62c6a5a0","executableSha256":"a68b4d0efb8c583551f53710e43d1b541424fa6ec699d75095af32b62e9295d1","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
