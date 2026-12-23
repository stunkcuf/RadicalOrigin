export const pack=Object.freeze({"build":3175,"bytes":4836936,"sha256":"f95b240254e89577494650c4fafb6e36969e4ab328954ee10d0ba0d00799badb","chunkBytes":65536});
export const native=Object.freeze({"build":3175,"bytes":4836948,"sha256":"7541a4db9a0ff9b5dd305229ca4a707bdf21708c3d5d1c6de738709575ab4b43","executableSha256":"7f875081a8d2cdd212356610e9567d7cd81656f4c440a7d55bf016861cbe8677","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
