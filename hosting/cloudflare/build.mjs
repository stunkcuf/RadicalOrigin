export const pack=Object.freeze({"build":3198,"bytes":4914568,"sha256":"5bb51a661f8121b619e997f2832575d2a138397f4428310f0ed03256c0c3a766","chunkBytes":65536});
export const native=Object.freeze({"build":3198,"bytes":4914580,"sha256":"75a01250c0d1b3d90dc493c125dab3a8779483025676e8070657bf074857ed0d","executableSha256":"c0c57019b8474c7bd78f98e60ac442bc65626b70f447e658f389a522cd81d27a","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
