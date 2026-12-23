export const pack=Object.freeze({"build":3160,"bytes":4772696,"sha256":"2bc81725c48e2fe2d4be8a0bcf45234eed7cdfe708bcf2231773875ead49f7ae","chunkBytes":65536});
export const native=Object.freeze({"build":3160,"bytes":4772708,"sha256":"80a8f36362d3961983064ff3791d2f12520c97ef4e0a57e0583ade37be8a092a","executableSha256":"f5ef70fdc922c9e8ae6395c87c483a1958cbb7d70c2c16afdf45f2c211b58637","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
