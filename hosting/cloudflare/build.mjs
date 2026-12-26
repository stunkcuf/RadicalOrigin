export const pack=Object.freeze({"build":3238,"bytes":5061416,"sha256":"e1425e730968bf35354ef2aca2e238e73c3c05fdbeaa2d84951a3851002cc066","chunkBytes":65536});
export const native=Object.freeze({"build":3238,"bytes":5061428,"sha256":"44550979efd2d2faedee2a5ae8f81182e65b25e072807e355efd8db97306455e","executableSha256":"e90cbfdb66d20d589886781334ad8cc9f4d319b855aa2b2bfb578c0910657742","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
