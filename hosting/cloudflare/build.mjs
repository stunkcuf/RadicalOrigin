export const pack=Object.freeze({"build":3216,"bytes":4986728,"sha256":"a8624438d8174ec88b36b8c874316fa1f9a10ce191aacf53a2c85ea2ecd6f229","chunkBytes":65536});
export const native=Object.freeze({"build":3216,"bytes":4986740,"sha256":"3093a86bd35b1e355434c4bde854417cf76bc4e96fa0b9ebe67771fb730654a3","executableSha256":"e5fdfc7c7a7f5330923f6ee3544b5beae0207c4abf29ea07c3e0f65965b6a487","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
