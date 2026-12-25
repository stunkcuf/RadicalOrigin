export const pack=Object.freeze({"build":3231,"bytes":5038824,"sha256":"6da94cb18e65b24be9d84b7cc908dfceba6a47491179c78a102a475f45894ffa","chunkBytes":65536});
export const native=Object.freeze({"build":3231,"bytes":5038836,"sha256":"19ecf28e2319d0acbf8e029a38248283fe6bb6b0b44bfeedc8bf718ea0780094","executableSha256":"b8127beb38d4443cadf17a3ebbd0fce44c32837bb1f831023e5ce57af58036d0","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
