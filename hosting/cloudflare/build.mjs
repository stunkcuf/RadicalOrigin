export const pack=Object.freeze({"build":3244,"bytes":5073608,"sha256":"f91e50556b38bfb5f351ac2e283c803fe9347d6a29d479e447cef4ddc299eb30","chunkBytes":65536});
export const native=Object.freeze({"build":3244,"bytes":5073620,"sha256":"63d9617246e46b23d57136f045f075cdb705c6544aa664d6161d62cff9b83b37","executableSha256":"6e2dafbb0906a0401b99d669040885a30b58c411ce1eb9785e2bf96fd6bfccfc","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
