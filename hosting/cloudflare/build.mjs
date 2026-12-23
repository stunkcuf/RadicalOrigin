export const pack=Object.freeze({"build":3161,"bytes":4781352,"sha256":"026eadfb04c03c4190773845b70267c08dbf27dce73ea10b0b8545342c759634","chunkBytes":65536});
export const native=Object.freeze({"build":3161,"bytes":4781364,"sha256":"0c2cb15dc7316aba56ea168bcee29a567c2726957c42de8926d4b3a49b021f69","executableSha256":"0e1a7d04ea5b550fa100343aab00f5d9842ce9aef7fe9435f911353580a85e73","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
