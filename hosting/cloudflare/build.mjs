export const pack=Object.freeze({"build":3153,"bytes":4747352,"sha256":"50339c6c89ca01bf227556066fd3468c38fec730fc8b527b995d0f6cead4b9c0","chunkBytes":65536});
export const native=Object.freeze({"build":3153,"bytes":4747364,"sha256":"632752760e4e2f04f2ef5c66439db3da6dc8a8b09aca8016a07283490eb283ae","executableSha256":"6e9741bff257ddfe028223029022c95684b554b4744c6257c16b74f1e5e395c3","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
