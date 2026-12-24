export const pack=Object.freeze({"build":3207,"bytes":4956584,"sha256":"f2576ffd9c5a5f34c08add9a62f6316fdd0ab53eed76eae9990d3c37a911c254","chunkBytes":65536});
export const native=Object.freeze({"build":3207,"bytes":4956596,"sha256":"a60077bb8fbe05994be62dc1b10c54158e90e3548deba544b1263200fd33d6a6","executableSha256":"0b7e6a17d4f86262714df0a5e9fcc8eedaa7de7c1235dbdcb168caf66b5b33f0","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
