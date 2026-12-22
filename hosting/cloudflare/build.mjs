export const pack=Object.freeze({"build":3147,"bytes":4724872,"sha256":"17590bfc9be5882ffa085ab3149039e2bcfa9e912a4b406fddc47a7e23c075c3","chunkBytes":720000});
export const native=Object.freeze({"build":3147,"bytes":4724884,"sha256":"9ffbd4da98ff97171fdaf733f0fd5b3111f198dca3518d86112ebc2c90870309","executableSha256":"81a00f2cbb8e2158b1de6e37bb06f540da4ae87993cbd4aa771d33a93950a5e4","chunkBytes":720000});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
