export const pack=Object.freeze({"build":3168,"bytes":4812200,"sha256":"099f6ff0f32a2e4d4e55f6283238a9513b9d5e2f563abd76f11f42afac895963","chunkBytes":65536});
export const native=Object.freeze({"build":3168,"bytes":4812212,"sha256":"e2a411f7c2fb4c687cf057e878e81e87e2173f07c62aafd2defdb91812d36a5c","executableSha256":"c3d3c81fb8f222b310354419ec2abf83fd388e0bcdbc46a299bff97c40d12095","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
