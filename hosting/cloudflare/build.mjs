export const pack=Object.freeze({"build":3248,"bytes":5086984,"sha256":"39105353b65a76d4a360ea37414e660a40c45ed2ce0aa326748038ba2a848e20","chunkBytes":65536});
export const native=Object.freeze({"build":3248,"bytes":5086996,"sha256":"9bb5c0118d3e76a009d77babd18aa75982186d4b2aa05a1f78633bdad286ee62","executableSha256":"f8c393d3c355f1f5c29bcb2932ca44b7fd497a7abbb037a5e1dd3f0eab1c2926","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
