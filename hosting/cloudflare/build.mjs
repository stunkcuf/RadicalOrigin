export const pack=Object.freeze({"build":3214,"bytes":4983464,"sha256":"039084243004ff2bb3d1024ae482735c8f5f947d0cd1890906d26d88974e140d","chunkBytes":65536});
export const native=Object.freeze({"build":3214,"bytes":4983476,"sha256":"236a4f622bd3071f0b1e9296878cf324f82bc21dc53cddb20cd031d075077a1e","executableSha256":"165a263d86cf6431bdf3412f916737c49aaff30c94edd3bcdf2600970a3a0c3f","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
