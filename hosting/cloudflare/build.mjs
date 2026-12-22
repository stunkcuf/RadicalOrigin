export const pack=Object.freeze({"build":3136,"bytes":143958972,"sha256":"e861d447fd4acaf7138348302ef84726235e233d891a25ae7491d8150ae57422","chunkBytes":720000});
export const native=Object.freeze({"build":3136,"bytes":143958984,"sha256":"68accfa454d4f207545089a70b631a254bec41e7988ed02dc6072f562c350344","executableSha256":"a8fb0d4e10888d13dacd1126e2bc74e4960b63d69c236ce39de5bb1ff7d7ea35","chunkBytes":720000});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
