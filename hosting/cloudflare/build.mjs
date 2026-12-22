export const pack=Object.freeze({"build": 3131, "bytes": 137798564, "sha256": "f25454d123f862bde99d8109829792ac7347a93f1de21192a0e2b95b5af75f41", "chunkBytes": 720000});
export const native=Object.freeze({"build": 3131, "bytes": 137798576, "sha256": "e161b8c0c074b5ca655b2c08ed783c69c3debeb434885e0c56339bbc17ebd306", "executableSha256": "aa4ce1adcb8ea9822e5cedb1bce6703aa038be65d493195bf392dd91effac64d", "chunkBytes": 720000});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
