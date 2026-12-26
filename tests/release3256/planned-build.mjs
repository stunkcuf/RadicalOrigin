export const pack=Object.freeze({"build":3256,"bytes":5114200,"sha256":"d808e8f8becab5207dcddb6b5e9eebead08b1d4001e6fac4e078266fa11ad6eb","chunkBytes":65536});
export const native=Object.freeze({"build":3256,"bytes":5114212,"sha256":"7b75477b7df82becbcac47053a924ec19158cbdbed098dff2ac180d80086023b","executableSha256":"20e122de40017bcbdbf2f87284326d6399bf84eca33e09ce06090c2189736f4c","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
