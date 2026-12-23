export const pack=Object.freeze({"build":3170,"bytes":4821992,"sha256":"1b3668a657b2d83306cf4938bb3b8781d7a4f60ec0de18623acadfd7e08a83d0","chunkBytes":65536});
export const native=Object.freeze({"build":3170,"bytes":4822004,"sha256":"edc0a51ce2ba03b873fc7011c00bc742ef326eb19f5061f9139b3183290e8dd2","executableSha256":"9bbaf73b96bdfc42fa16a862cdcf004388263aeab2ea105a24678a2bfcf16f91","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
