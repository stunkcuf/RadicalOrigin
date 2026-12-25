export const pack=Object.freeze({"build":3230,"bytes":5034600,"sha256":"daf349988ebcf6a6bed0ee5fb3dca92f3c6208448a12be69e18e3d5c351a5470","chunkBytes":65536});
export const native=Object.freeze({"build":3230,"bytes":5034612,"sha256":"c9c4e73ddd20b8ebb5cb856d413d262f0f0b9df601df3dcc71b1a0e66e6f7263","executableSha256":"3659229dcbdf620b1220ca2d09f944fde790ca28020f884cf14e7eb917bf2a90","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
