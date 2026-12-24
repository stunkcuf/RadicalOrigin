export const pack=Object.freeze({"build":3188,"bytes":4878792,"sha256":"538fea0770ea4a3d5f540d24b213e29f39dd1cd083fb60debcf5006157e1bc72","chunkBytes":65536});
export const native=Object.freeze({"build":3188,"bytes":4878804,"sha256":"4bb343810e1d8ebf27e3fc76f109a92e9666d9c688a9ae6f5c82fcede961643a","executableSha256":"3bbe9f493014a41020f27149cab5bbbaf90be8491a3fd0527eea2f4266515c2e","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
