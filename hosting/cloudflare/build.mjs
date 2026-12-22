export const pack=Object.freeze({"build":3151,"bytes":4740968,"sha256":"dcf24f1082f45cb8520f779a34c455a8c345d66b4c8b036b93cd1e2dbd0f2a4e","chunkBytes":65536});
export const native=Object.freeze({"build":3151,"bytes":4740980,"sha256":"cc4c561b3c8691359e63c832d691b3edeaaa363ec60eb4236003ad599d0ecef2","executableSha256":"0cec6e62302e16fd7b69e2e14587f5bf556855efb2abd323953a0ffbb99f8bec","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
