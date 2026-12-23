export const pack=Object.freeze({"build":3182,"bytes":4862824,"sha256":"37b5f44e0846a00a427f01c8bcbc22bf82d8968e3c81f3625ad926f9ae75819f","chunkBytes":65536});
export const native=Object.freeze({"build":3182,"bytes":4862836,"sha256":"20259c3252d210f7cb3e3943d8a6001d99ddd02e32349c6cb19b2a43ce312b2e","executableSha256":"91c831b8e2f8af05e111791f30e5062123a1fcce8bff01b7c78390bea14ad73a","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
