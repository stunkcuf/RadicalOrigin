export const pack=Object.freeze({"build":3138,"bytes":143991700,"sha256":"b26e3969487d296906089040d2222b1ec270b9b56fb34d2f5e5e3c48c9219cc3","chunkBytes":720000});
export const native=Object.freeze({"build":3138,"bytes":143991712,"sha256":"e33a1d4f43696a5d2862a016000925b95b5916f100312c511d0c32c36a5379d1","executableSha256":"5b79399e8fc4c643aae2e6e6dce167dd9db0a0e896b74ea07e0971c5de7bdc1a","chunkBytes":720000});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
