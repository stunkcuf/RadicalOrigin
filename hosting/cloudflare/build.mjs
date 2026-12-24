export const pack=Object.freeze({"build":3206,"bytes":4952552,"sha256":"2b74e9e53dfec7d9104f286f47cc63d36c7ba9e062a2e0ac8e29cb7024aff9eb","chunkBytes":65536});
export const native=Object.freeze({"build":3206,"bytes":4952564,"sha256":"e44a15def886c94923a9b65fc8a994e285900eb26e204b5aec987b1906fdb3a9","executableSha256":"16bd86c60408d158cc55b93f183e0278870af88379e9f123cd6fe653b4d6b14f","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
