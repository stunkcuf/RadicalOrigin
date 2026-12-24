export const pack=Object.freeze({"build":3193,"bytes":4899080,"sha256":"d282592bac58561780aaa5e7e16fff4ef45e51177dfe19e3a7fb2a5fff8c8bd8","chunkBytes":65536});
export const native=Object.freeze({"build":3193,"bytes":4899092,"sha256":"05b66bf66344e6186b75d6d68921f3e949e498d9006f21fe4ec8fb1cbdca545c","executableSha256":"4974e28a620c6cac530daa628589b4e0698a3d191ab35dcf96f5e27b235437d7","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
