export const pack=Object.freeze({"build":3237,"bytes":5058728,"sha256":"52615472b5d71a3c2989c55e64ce763bbeac4a3af96eff17c2cf238983385854","chunkBytes":65536});
export const native=Object.freeze({"build":3237,"bytes":5058740,"sha256":"1abc238852602bdd665b5c2ea5c6986361a12d10927d81637b2037570a7bb9cf","executableSha256":"7d30a99bde41b81f2772db762355febae2a8071d3e814fd38a2068fa890d8e71","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
