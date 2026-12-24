export const pack=Object.freeze({"build":3204,"bytes":4945416,"sha256":"501f40b06f0714675f6fb0da46a00ee41dbf4778def183571b0c112cc2523cc3","chunkBytes":65536});
export const native=Object.freeze({"build":3204,"bytes":4945428,"sha256":"382c641aef031ff8ab0ffb07cfbaec9ed0a2ca098ac76bec84d2a73ac4ce61ae","executableSha256":"450d7105b07d8810827947ca75fa73e9420b92bcdaceb994a0ac7b37519f2988","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
