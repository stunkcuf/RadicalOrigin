export const pack=Object.freeze({"build":3142,"bytes":144024364,"sha256":"611ca5f04d3a6dd6fd5396a706f471f70d60ecf79946674ca4a52f72d8f732d4","chunkBytes":720000});
export const native=Object.freeze({"build":3142,"bytes":144024376,"sha256":"bf7f7b09e06d5d556d8cd2fa50c1e5af3e01e4a37f6d0d653f124b05938cf816","executableSha256":"44abd9c1d4ec672001a0f60f53d46f707fee58d6b706248d98cbf53c0108c2d3","chunkBytes":720000});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
