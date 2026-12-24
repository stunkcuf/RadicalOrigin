export const pack=Object.freeze({"build":3194,"bytes":4900232,"sha256":"b6d49a6cd910607d2278f31777848d034174dca200ab3c8946da69e5f07fe8fd","chunkBytes":65536});
export const native=Object.freeze({"build":3194,"bytes":4900244,"sha256":"4f128f57c24a02d933e6c474c84d31f18f8ad008d47d8c9547a704bc34c2bca3","executableSha256":"db7e608bf76bd9df749bc3e9f0f9d2e38735895dc814fe5c83ef75e4ffbabaaf","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
