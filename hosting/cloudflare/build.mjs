export const pack=Object.freeze({"build":3251,"bytes":5095144,"sha256":"d24ea2356e9d6768d3464acfde33da018a093dd370720f2903a54906e666c835","chunkBytes":65536});
export const native=Object.freeze({"build":3251,"bytes":5095156,"sha256":"2f5e0cbcd8db97827d5b00794da1cd1d466b2fd518ed45de58398dfe2194c522","executableSha256":"66e1217c47ce9b51e80ac2401c843ca0a0735b2ffbdae569d752a9cf9d4c3199","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
