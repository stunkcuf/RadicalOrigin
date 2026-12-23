export const pack=Object.freeze({"build":3163,"bytes":4791016,"sha256":"57deaa84495550e147ca3c818c813f4286c60215e478815df9ab67df204a5b3f","chunkBytes":65536});
export const native=Object.freeze({"build":3163,"bytes":4791028,"sha256":"c0898ec6490d0081a133f5c90a079d59820c29131b2d5cc692eefba67deae4fd","executableSha256":"3bad2d675b633274e9c70ee69b947b79369e413b17a69c67da1bdfc179859e56","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
