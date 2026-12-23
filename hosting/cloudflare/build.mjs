export const pack=Object.freeze({"build":3173,"bytes":4833064,"sha256":"04198dbaec9bcf9673047a5b5abeac0dcc9cb52a8710b4c5cafe67d27cc71200","chunkBytes":65536});
export const native=Object.freeze({"build":3173,"bytes":4833076,"sha256":"24e5e154d84a4695ce74d0f6e3f179d5e67996179774d73f92914019af098b8c","executableSha256":"d15292bee39aa9b573452d49fa6ad79a0269e3f7c91e4fae93ff0818bc5289c6","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
