export const pack=Object.freeze({"build":3196,"bytes":4907592,"sha256":"4639e3c430f4a26fbf46030526f7ea1c22db65b717e70b31d99523bbbaf4dae7","chunkBytes":65536});
export const native=Object.freeze({"build":3196,"bytes":4907604,"sha256":"fc546672f42592ab48c3dae3cb416593c32c03d7b55825482a2fcf10e82c2f6c","executableSha256":"040667a4a6718d7a226a11d7d5ce76734a6342331a584c2b5e4613cdc89f28b6","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
