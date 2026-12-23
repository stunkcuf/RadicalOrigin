export const pack=Object.freeze({"build":3164,"bytes":4792456,"sha256":"0cc3caf9be9288323fc59e3ee53bd5cb163b1be9eac7a0008ece77bd37aba7ee","chunkBytes":65536});
export const native=Object.freeze({"build":3164,"bytes":4792468,"sha256":"5712cbaf040d1c7af0d4c0535c89545c8c6a7a1a62404d2f417294233a2c0415","executableSha256":"31d4544cc9297045ec1450a7159d9814408b69dc173fbd7bfbd7d672f1e93e14","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
