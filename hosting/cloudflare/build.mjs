export const pack=Object.freeze({"build":3229,"bytes":5034280,"sha256":"8bc2e954734a82410320a6a083679732862f844eab9af97505f1777b04f63258","chunkBytes":65536});
export const native=Object.freeze({"build":3229,"bytes":5034292,"sha256":"26dd11b9694cee354b6ccd43eea4c4ac5644c6dfd49a9e31e8f2c65f20b39f02","executableSha256":"ff26bace5899519882814f71c9aa833774c0b61c2af84811a18e10225c46a285","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
