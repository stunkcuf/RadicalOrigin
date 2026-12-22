export const pack=Object.freeze({"build":3158,"bytes":4767192,"sha256":"fe731be2ae831756419ea2ad142a702e9f7e94547bb9b587b111ac5c14f79af4","chunkBytes":65536});
export const native=Object.freeze({"build":3158,"bytes":4767204,"sha256":"321d00d8a0c7a7aba726b0bfa665ff28044ca35f23953a2e875d3b112bbfa61a","executableSha256":"b8b8c0cbf0f77732f37313f3fe915316c4aa24b76052e434124bd7ddac5c07ea","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
