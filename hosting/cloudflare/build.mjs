export const pack=Object.freeze({"build":3246,"bytes":5081704,"sha256":"ce7801d119efbc9e5dc6c4393686d61f2e6afe5d0ced5fa59e8e24b20d980fac","chunkBytes":65536});
export const native=Object.freeze({"build":3246,"bytes":5081716,"sha256":"ed4e07dfe5061766bff3812072fa2cc956cc81c0c0c1d0657d8b7abcf629c8b8","executableSha256":"770a48d12d12f072c6487e52a3302d64fbd1452b516da2db5747b8e031f3d525","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
