export const pack=Object.freeze({"build":3185,"bytes":4869224,"sha256":"09216c76d669d163d9555c4da8aaf6958aebfc3d508a04ae3eadbe8bb76fe2e2","chunkBytes":65536});
export const native=Object.freeze({"build":3185,"bytes":4869236,"sha256":"8da52d8823a27f6e5b8dc21d657e5b7d85d4326609ef670fc173ce5efa3552f4","executableSha256":"ae7204d9267d95f16d47c14fd6a5529293074f643304e6ac10dfe1a7cf19f10c","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
