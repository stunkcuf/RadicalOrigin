export const pack=Object.freeze({"build":3208,"bytes":4959176,"sha256":"e61e4285184cc4fb81b51c946c33e49c8ef4da81e56fb7bdefc3f2b8c53a4948","chunkBytes":65536});
export const native=Object.freeze({"build":3208,"bytes":4959188,"sha256":"69dfb280ff627642117308f035993d6c875f942e60945acb26da4571afb11078","executableSha256":"09b4b903037c2ec22bad82ae5b5bcb369ce1736160111b8f63ae12f39a469a2b","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
