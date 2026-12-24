export const pack=Object.freeze({"build":3200,"bytes":4922376,"sha256":"fb6ff1cd65297a188aa3f3fa139b6cf49f9256984a7ef5662da9a92e36d2cabd","chunkBytes":65536});
export const native=Object.freeze({"build":3200,"bytes":4922388,"sha256":"16b52653bc09e25fec770d95ae5cbbae172d90738beb9f8bfde156778c83de82","executableSha256":"ddeddb03aeb12d1bb10c703e6bc3e24941a3a3c4ceb83b38689c77046c44084d","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
