export const pack=Object.freeze({"build":3235,"bytes":5055848,"sha256":"fa7dabca3d2ee7ce2ffaa8430bf91300604619660b97291f9b4cff4bd587e19a","chunkBytes":65536});
export const native=Object.freeze({"build":3235,"bytes":5055860,"sha256":"f45a2dcce6ac57b61b769a552108f9e1adad032783fc306c8604e1bb741c5337","executableSha256":"47de5e560c84a6aefe81e29662de4d98d3ab077452a70cdb1cc7ef5c62709b7d","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
