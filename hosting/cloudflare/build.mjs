export const pack=Object.freeze({"build":3212,"bytes":4975208,"sha256":"c4ad992892d75d78cb33549d92b5919a790610e0750e9b65d2bc505ec78d689c","chunkBytes":65536});
export const native=Object.freeze({"build":3212,"bytes":4975220,"sha256":"f7ca7b89c2efbf317aaa62b05a81e4b650b3e73a46ccccfed5492f0461dc6168","executableSha256":"352fd876d13578a881942426f94a09453cb682f7fab2a6d0a5df4c84ad760d7f","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
