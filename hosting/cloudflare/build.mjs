export const pack=Object.freeze({"build":3220,"bytes":4998312,"sha256":"882d42b12778b950658d6f17bb97349f1136c85a6bd3f3dafca8e73569176263","chunkBytes":65536});
export const native=Object.freeze({"build":3220,"bytes":4998324,"sha256":"3f851bad7fc5f72000a453e2861a3f6bd72d3e282f111ac54b7e533a23d0a04a","executableSha256":"d7b128fccff3147908e139e3135b17de71527c08257e7a325d36e8aa2915abed","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
