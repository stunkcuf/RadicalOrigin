export const pack=Object.freeze({"build":3240,"bytes":5065160,"sha256":"3ac124c71e93abf3b4759a9d669ec39f653a3b07916617716d1b461238a76e3c","chunkBytes":65536});
export const native=Object.freeze({"build":3240,"bytes":5065172,"sha256":"66f3324d28d5e7bae7e18cb11ffed7cf3cbcfff0d5b042f8f62fa49b0d8142f0","executableSha256":"19c83a3063289912c59ed9fc0e1196cdfca23aa9b014edb205d8373f6aaf661c","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
