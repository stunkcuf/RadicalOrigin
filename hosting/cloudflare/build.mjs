export const pack=Object.freeze({"build":3166,"bytes":4807112,"sha256":"1feba086d2f5608688e73f2791bf3429294b794dcd239add27c6b50158d5969b","chunkBytes":65536});
export const native=Object.freeze({"build":3166,"bytes":4807124,"sha256":"b7de444b74ac0314dacb22cf81b2eb0993f51d033d94c489baab17abcaed81d7","executableSha256":"021d06fc562f3486a6f1a6a90548a7b2d48ece6fa5895ad717059c007ee6213e","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
