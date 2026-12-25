export const pack=Object.freeze({"build":3227,"bytes":5028712,"sha256":"eeb1401c4a4edf5ce68e7cb6554e00ab981fb625529dafac59013a6cebddbe85","chunkBytes":65536});
export const native=Object.freeze({"build":3227,"bytes":5028724,"sha256":"ff8508001d6a3de91d358b90d4def2f7373c6e57b21c4cceb727ad31f0b1464f","executableSha256":"f7996f151d4fe0e0692a58fde5ae12f9aa413d862d474add2779e9a58f1a55fd","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
