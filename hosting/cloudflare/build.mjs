export const pack=Object.freeze({"build":3210,"bytes":4966856,"sha256":"efad5f93df09984ded95e0ca1238db13200dead0ee4715730689eaf9ad0b674d","chunkBytes":65536});
export const native=Object.freeze({"build":3210,"bytes":4966868,"sha256":"cae57db804ef6f1314e7eef46001e1fb28f3f0210e1d23787b47fe239d60bd48","executableSha256":"b1ad5bb5239a250a91ac9c153155da84291709f7150e43a154d2dc54d562b12f","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
