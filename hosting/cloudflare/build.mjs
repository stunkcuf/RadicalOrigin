export const pack=Object.freeze({"build":3155,"bytes":4754648,"sha256":"1fe5515bddfdb35eae8e67a74967017c924ef50165725f487b8e0739b0e30b63","chunkBytes":65536});
export const native=Object.freeze({"build":3155,"bytes":4754660,"sha256":"03bc531645b566200321933a762a514fd4f1ebdafaf93aacd23394a4dfa6826b","executableSha256":"797902ac46db4b7f1352d9591b2013da2dba20b785f128eb2e71da34b99795d9","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
