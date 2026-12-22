export const pack=Object.freeze({"build":3156,"bytes":4760600,"sha256":"f28510fa72d515804b752470f61e97db41565b6ce88e6afa55433da475282bdd","chunkBytes":65536});
export const native=Object.freeze({"build":3156,"bytes":4760612,"sha256":"f71a8b50ec7e6b0438ba0f2491d9b74d3d9d37fe021590b3a5d44bb41798cbf4","executableSha256":"f808915ed6f531aa1651203950c4b94649795afd708fce5c28042f06456ad50b","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
