export const pack=Object.freeze({"build":3197,"bytes":4910344,"sha256":"f6158d8a56c754aba173b265698234c8d83e1b7c219f374777cc77be3a7b0c99","chunkBytes":65536});
export const native=Object.freeze({"build":3197,"bytes":4910356,"sha256":"a7677696cacb82fb319e204b61dc2e61f802c406a7b51ef2ef8065f96f6271f2","executableSha256":"4d643ce62bb3dc30379f6157cb34f47ba499f52fcc2a672dc6c6ec5783009d2a","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
