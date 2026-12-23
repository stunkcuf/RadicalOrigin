export const pack=Object.freeze({"build":3162,"bytes":4788904,"sha256":"72666f578453466f537b41a3905c81c99b8742f1688f11dc649eb4b25e632a4e","chunkBytes":65536});
export const native=Object.freeze({"build":3162,"bytes":4788916,"sha256":"4b87451573565a2241e64b16d596b72f3d3c7cc8a1a9636723e5cbf44b234cad","executableSha256":"2713b1186b7c4460bd05a9c0187f77306cef46ee8040593c9fcab2c6445cfb69","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
