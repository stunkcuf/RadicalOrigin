export const pack=Object.freeze({"build":3150,"bytes":4736456,"sha256":"fefe5e26f28b31380586360d02a77ffcfe705fbc473cadce9de0f18e67d562da","chunkBytes":720000});
export const native=Object.freeze({"build":3150,"bytes":4736468,"sha256":"e06c3f40535326e60a436c0f8fbdb1c687f8a972ca5c4e441e909c4612594a70","executableSha256":"53093dcd1de0aaad18e8aafd00337833f81afc9daef6137b065fab9e753af265","chunkBytes":720000});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
