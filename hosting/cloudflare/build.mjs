export const pack=Object.freeze({"build":3201,"bytes":4926632,"sha256":"0f4cc533c02101b63192e8b1a8150f0a723fe41af90d7aa3c4226d178036787d","chunkBytes":65536});
export const native=Object.freeze({"build":3201,"bytes":4926644,"sha256":"245530ed0317843a28ab5aa2edde3838886ea6e653a6e7dbf6f7840328d838f3","executableSha256":"e563d277e789bb70fb34aed22662ffc72aabe7a64ef87583021285ac4d1c0f20","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
