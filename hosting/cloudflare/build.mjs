export const pack=Object.freeze({"build":3174,"bytes":4833128,"sha256":"023437acae12a7c1c8f890471a719f252facb1a80bcc9485315e78ae25b1c21d","chunkBytes":65536});
export const native=Object.freeze({"build":3174,"bytes":4833140,"sha256":"37dd0c3e88b74ee4d1aee56ad4c5421cba182720e5198ce44acecc86797155c3","executableSha256":"6a1ce6bfff8957bfe5fba9f57a8c8075c02ad57b42c25fbbf6434cb3afd17074","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
