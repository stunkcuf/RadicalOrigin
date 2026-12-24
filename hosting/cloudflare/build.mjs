export const pack=Object.freeze({"build":3199,"bytes":4916616,"sha256":"3b015ee2d2ffefb055c0a482d3672203a1db5fda4af7e07222b6cca788803e3b","chunkBytes":65536});
export const native=Object.freeze({"build":3199,"bytes":4916628,"sha256":"81aec074bb18a3047e9e9f1684c3df7c49b09c8f18247d4a3fc0dce8c4ef58e0","executableSha256":"b48c1d98639c02fea11c68511fd45d4d7408c5c3fbe2185a85c8d95bfef68ca5","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
