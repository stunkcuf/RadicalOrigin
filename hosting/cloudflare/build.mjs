export const pack=Object.freeze({"build":3219,"bytes":4992936,"sha256":"674fbd26c3dade16f660e5be53685fe5a49b930987e9cb0b62c298c03ffb7555","chunkBytes":65536});
export const native=Object.freeze({"build":3219,"bytes":4992948,"sha256":"5ca1c8b5febda43d9acd3c207c2511525cbfb0d67d232b0d17f63e2c7a6d0773","executableSha256":"c98e05ddc737de2396beed9f1bbc1675d961b874526d755a73bc3f1b65654385","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
