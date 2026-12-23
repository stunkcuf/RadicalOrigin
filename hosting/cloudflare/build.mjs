export const pack=Object.freeze({"build":3165,"bytes":4800776,"sha256":"34ac6465703b22267d4ce7f8c1d720badfcb1e77b620b33a504d9ab1fe2fd68f","chunkBytes":65536});
export const native=Object.freeze({"build":3165,"bytes":4800788,"sha256":"c5f9c8344c9b3ac8020fd501a758330848e7aed977162625975d3a9d793270f0","executableSha256":"4ed46d6daef2af9b4df24a819fb27ae9532a91032eb0cc9b84c487cae9b105c1","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
