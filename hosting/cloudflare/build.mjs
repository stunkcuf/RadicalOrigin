export const pack=Object.freeze({"build":3195,"bytes":4905320,"sha256":"edade52c4ec88dcf6a982d807bcc901ab5f8f4f2d2a18900ae46e7726d7c04ab","chunkBytes":65536});
export const native=Object.freeze({"build":3195,"bytes":4905332,"sha256":"e597f65ee62250c2bbaa211cedcc355696e299b91857701e5024ac27c28b4627","executableSha256":"7d733f22a1a420159bafb67ef067d4d9df7ad985aa031ff7dda2b74e61cc50a8","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
