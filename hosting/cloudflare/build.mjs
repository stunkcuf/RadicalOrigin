export const pack=Object.freeze({"build":3250,"bytes":5092648,"sha256":"94638e2dbdfe726c9797cb5a66fe307f8574c4afc251eb7c054018a3e9048e1a","chunkBytes":65536});
export const native=Object.freeze({"build":3250,"bytes":5092660,"sha256":"2ccd2da19d270e973d88c14c54f1636d58b35392aeb920574ea893f6640d7b0d","executableSha256":"921e9f1e51167a12b01e6420783ca2753515762f1fdfd5c38a6f1919fb5ebb7f","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
