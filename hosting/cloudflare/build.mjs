export const pack=Object.freeze({"build":3254,"bytes":5104040,"sha256":"147e4f24b8b272ba0d35ccdf6b7dfb1eb301df36ebead12d6b0fb6634e41cdae","chunkBytes":65536});
export const native=Object.freeze({"build":3254,"bytes":5104052,"sha256":"1edb2d19f29c27767358ef1c815fd6466ca959c35087af15a418b4ce03cb4b4c","executableSha256":"a2f500a441cfa9e93918641430f05d21169d20ec99ba41315630866323b1c8c8","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
