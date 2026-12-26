export const pack=Object.freeze({"build":3242,"bytes":5071016,"sha256":"ea122b59f9824d8b48b1ff9422d1699b9b99f8b6c976c5200616935001eaf752","chunkBytes":65536});
export const native=Object.freeze({"build":3242,"bytes":5071028,"sha256":"7c73eb6eb4ce1080bb748c5dc92cf6dd7d6b9e811dcaabc95ecee99da12416d5","executableSha256":"d2baf1b8453c3310018fcdb470b011b178ec483899a0e33176eb4221bdb29612","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
