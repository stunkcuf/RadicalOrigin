export const pack=Object.freeze({"build":3247,"bytes":5086248,"sha256":"22f4356969be97ca83188f58954445aa4f0d61ecd75f84cae571b949b9f4d2ec","chunkBytes":65536});
export const native=Object.freeze({"build":3247,"bytes":5086260,"sha256":"3500dfa91037b232c56a0a0b63a0b3078d3315903d01431f8582e39095407718","executableSha256":"e162a266c5cf4c83e3fa83ee8aec75bf1780528d5f2e854ce744273e045d23c0","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
