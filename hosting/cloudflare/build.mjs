export const pack=Object.freeze({"build":3226,"bytes":5026760,"sha256":"dc109997bff6a233cf0cbaa82b21b7ea467f2678bfe0f91324aedfcc6ac1f6c8","chunkBytes":65536});
export const native=Object.freeze({"build":3226,"bytes":5026772,"sha256":"4c777fc619d67055e93fe0f8a0e032a473a612718933b6cba348313b23f35413","executableSha256":"457bb45b9e448480d74d987f329c49858f446af9c5856e4361cbc47266b460c4","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
