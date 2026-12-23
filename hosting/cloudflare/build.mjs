export const pack=Object.freeze({"build":3183,"bytes":4865448,"sha256":"815b0db37b03b27793ddb905db33b5f4706633b470be67e2e37a4471bfc06342","chunkBytes":65536});
export const native=Object.freeze({"build":3183,"bytes":4865460,"sha256":"10b929667716b503febbc512ccb1b85ac02534b8cebf5dd384761088aba45adc","executableSha256":"58a34c249a34f0c86af8788e1ccccc2f3050fcb1e428b49c4c2a38838416e58a","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
