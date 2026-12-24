export const pack=Object.freeze({"build":3205,"bytes":4951208,"sha256":"80183a9f31a88ca6a70a88a9c9215ee397fe31a3d0c58b5cd498fdd3f90b02f1","chunkBytes":65536});
export const native=Object.freeze({"build":3205,"bytes":4951220,"sha256":"0c3cfd2ac7a401c9fba6cc92c07914874e3451480d5005474bdc1f43784715f6","executableSha256":"6182af8ba25a890b05328fd875aa8a60bca5f0e7adb5aaded1e4897c86e50f05","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
