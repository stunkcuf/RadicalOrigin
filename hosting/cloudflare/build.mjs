export const pack=Object.freeze({"build":3224,"bytes":5017288,"sha256":"1d648cec3c8e347201ddc67d081a3a8dec6e2f283615442f6e6bbd493b54cf29","chunkBytes":65536});
export const native=Object.freeze({"build":3224,"bytes":5017300,"sha256":"4595e46dab1b08933da3cb83f1776007403f23d2ae3f3509ae28e968e8d967e1","executableSha256":"7e607cd0aac00dccc40e3ba5ba9bb167e81f626870f4cf27054e8a7c38040c0f","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
