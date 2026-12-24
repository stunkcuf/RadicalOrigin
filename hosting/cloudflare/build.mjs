export const pack=Object.freeze({"build":3202,"bytes":4929224,"sha256":"749afd30aba8421f425becfaea36d1b8140b8735f09618490fcf55c25649cf20","chunkBytes":65536});
export const native=Object.freeze({"build":3202,"bytes":4929236,"sha256":"2ee33fbded91ed60181885fcd420c1db551b57aee59c572ebe667205834ecd27","executableSha256":"fc6f5d4bbc470f9cf253a44d0dd7896357d2a6bcbd22424a491c2f25b8e2b796","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
