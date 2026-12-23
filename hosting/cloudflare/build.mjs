export const pack=Object.freeze({"build":3172,"bytes":4830024,"sha256":"ecd89071549258ae54a4a847446144f38e6dcc95c41b8546d09edc1d8cd8035f","chunkBytes":65536});
export const native=Object.freeze({"build":3172,"bytes":4830036,"sha256":"8e170cea21d7505a23c30ee6f2565ee3ed47152b68481b88edf1d3f40f14f8f6","executableSha256":"d99ae808f59bd65701176b424b7c7e7c43ed1b08016a5b2dd411576f9cd09cd0","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
