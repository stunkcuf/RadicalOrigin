export const pack=Object.freeze({"build":3249,"bytes":5087816,"sha256":"417c8ec852bd0be78fe540f0171772396df9496b8cc68b33ffc318e5530fab83","chunkBytes":65536});
export const native=Object.freeze({"build":3249,"bytes":5087828,"sha256":"cf9571f63429f91e09a65c5f70c4d63193e108bcdcb883444790e332e1891c93","executableSha256":"84077b78b2fc730bf41deff45fa6e7148366624b5f79906a431b3daaf0c5cb77","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
