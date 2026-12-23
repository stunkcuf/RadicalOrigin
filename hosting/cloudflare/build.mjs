export const pack=Object.freeze({"build":3179,"bytes":4851624,"sha256":"c7cfb7cda9f9bcf0794710e317cca119c1aca2731c5a49e8cf80082e5bce8f06","chunkBytes":65536});
export const native=Object.freeze({"build":3179,"bytes":4851636,"sha256":"7747b63d04dbd8d539cba1d3e0358bcfb2f85f143b771e1ade6e1cef1570a5aa","executableSha256":"42ff11e1d960667d265fe3c4c5f1bc6b4a3caaf4f734681124b5b155cc076332","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
