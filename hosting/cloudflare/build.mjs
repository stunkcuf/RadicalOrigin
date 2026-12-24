export const pack=Object.freeze({"build":3191,"bytes":4893128,"sha256":"49965dfff5228087f7d56156c6d3e72594166dfbb821c0c3d69feb806ee811b0","chunkBytes":65536});
export const native=Object.freeze({"build":3191,"bytes":4893140,"sha256":"ef03be975dbfa87ac8340a9c4e363a6458ac74fa3040ada554d7f407fc1de2b2","executableSha256":"83f853d2affd3b22827bd1291d75804a96a507652c8f19704c510f96c261066f","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
