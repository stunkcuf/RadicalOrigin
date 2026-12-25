export const pack=Object.freeze({"build":3232,"bytes":5043432,"sha256":"d4f5bb90392ed6c1f6ae6d38a657848766e6ee808343c82101702378af76d8fa","chunkBytes":65536});
export const native=Object.freeze({"build":3232,"bytes":5043444,"sha256":"c0be3110a27d6d5985dd13b8ba6a168cb270a5eb41931da9cac78a0b5afa630a","executableSha256":"15999c5562acd10cce33ac8d305586763a4ea4a9454db61becb1dd85a94c026e","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
