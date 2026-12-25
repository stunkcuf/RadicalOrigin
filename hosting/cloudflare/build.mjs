export const pack=Object.freeze({"build":3221,"bytes":5002984,"sha256":"58af0a6980c55255997af6d8d9cd34485d75052a4d4124879d24dc7458f7b5ef","chunkBytes":65536});
export const native=Object.freeze({"build":3221,"bytes":5002996,"sha256":"704c96607085d01e855a8d68133a31279da33018e03e5f170b6766bce62d65da","executableSha256":"e2d729045e488bd622be13be7a7ac90d1a97730eccab78f20d3a814c282a0bfa","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
