export const pack=Object.freeze({"build":3252,"bytes":5099112,"sha256":"c154968361b739eb1d36fbe20c57ea4992dace5e00efd30a9498f3b50f7e2ac9","chunkBytes":65536});
export const native=Object.freeze({"build":3252,"bytes":5099124,"sha256":"0ccdb7803e64c9e51f0da8b695eaaeb1915bbaf2336f4b9131880042bc5e964d","executableSha256":"a38cae30117273d1c67631740d5aabe7853d9200843409060fff89f9337574ce","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
