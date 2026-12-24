export const pack=Object.freeze({"build":3192,"bytes":4895976,"sha256":"ea4d95ef17abde1b395cbaab4bd2ef125314eefab61e71edcb656cb27f2de262","chunkBytes":65536});
export const native=Object.freeze({"build":3192,"bytes":4895988,"sha256":"733efa010aa45e5271f2e4c1fe0d80523d38082b8df1c785e1f22dd3e090e391","executableSha256":"7e88b7d1f372f886023f51f77053202c8e8b78018f29382612d77fa09e426374","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
