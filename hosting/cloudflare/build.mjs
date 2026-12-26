export const pack=Object.freeze({"build":3253,"bytes":5101576,"sha256":"a4d6ac3aa9d91ab991baa00c2a23ecba2865bcf089db8aa716ba7aca1697eca5","chunkBytes":65536});
export const native=Object.freeze({"build":3253,"bytes":5101588,"sha256":"632852dfb807cfa811b70efa00e134abfe4422456fbd272543d0899e55729fbd","executableSha256":"5ef914d331c6f96967ba6c4f2e0db40d6d4a4800092e35675476787f18a5a567","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
