export const pack=Object.freeze({"build":3177,"bytes":4847016,"sha256":"06464a4850f3891c946bbd6d702da1e594348447e9ff892e1fb6d8f73a360160","chunkBytes":65536});
export const native=Object.freeze({"build":3177,"bytes":4847028,"sha256":"cbb0403708fd6f613ab86e1a829f9885f13572478dd59872392a1890614fac7f","executableSha256":"bb101521f93c9c40a427bd2b75bcafcd01d75219c0a55a60f5197d884a5533bf","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
