export const pack=Object.freeze({"build":3225,"bytes":5024776,"sha256":"dc33438d074de73cdf5b7aa31da2baf0e761b5ce39db4e10a3ca4fcee728ae1b","chunkBytes":65536});
export const native=Object.freeze({"build":3225,"bytes":5024788,"sha256":"4c46565f9e21ef9bbc59d7b4b345fcf45e0e09d8a4e702cc01bfb2e2c6fd9a6f","executableSha256":"83a31f2f952a5099d1e9525399214a5cc90c2083da0415b661b06aead2b2855a","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
