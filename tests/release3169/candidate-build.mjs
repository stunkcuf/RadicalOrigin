export const pack=Object.freeze({"build":3169,"bytes":4815592,"sha256":"e8af088eb23169e0286775e2274b2bfeaa9080f3f2898414edfc334e11f46a8b","chunkBytes":65536});
export const native=Object.freeze({"build":3169,"bytes":4815604,"sha256":"b3fc3eababfc9d466fe7e0c49c23c814fe50cfa8e6e1aff615fd0f9a90651f43","executableSha256":"6ccb7002c3fa1254e7c58e0ae794f3ca7a732b3d6d09ca7caa99bc64e92f5aaa","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
