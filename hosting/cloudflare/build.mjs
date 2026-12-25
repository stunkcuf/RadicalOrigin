export const pack=Object.freeze({"build":3218,"bytes":4991528,"sha256":"2356824cdc9f2697d19aea628996a0fcd563c8e69a44837aa4f94a136aa40405","chunkBytes":65536});
export const native=Object.freeze({"build":3218,"bytes":4991540,"sha256":"44cf3f66fd06d1b8cb09ebf07e56d8bc19814903d8f5a76801eb8fc23a7caf65","executableSha256":"12715905e50bddf8b90accfee67361e874d70219741e3c190a4145ce8e8ff3c4","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
