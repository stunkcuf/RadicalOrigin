export const pack=Object.freeze({"build":3140,"bytes":143996280,"sha256":"faf9db67da9a60eda45630428e16ec0864f7db5ff6c20ced264a45ab218d11de","chunkBytes":720000});
export const native=Object.freeze({"build":3140,"bytes":143996292,"sha256":"9356ba84090aae0949a0ca0fa539448b83aabc08858ed765f924eab9111f9008","executableSha256":"62ed23d08d884c02c9a06df5fe0464af03a2f72f8d9094b452300ed5c76655da","chunkBytes":720000});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
