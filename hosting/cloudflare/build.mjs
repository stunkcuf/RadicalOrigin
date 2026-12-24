export const pack=Object.freeze({"build":3209,"bytes":4964712,"sha256":"9ba6d413b2d31a411118c94cb6760b4801f5d526d389eeb8bf5c5485f033cf6b","chunkBytes":65536});
export const native=Object.freeze({"build":3209,"bytes":4964724,"sha256":"82945b08ffb47574a8e8da1edee6c8604962f9305e675b0880528ca27801c646","executableSha256":"05e16334093b9ccfdd79a7b25e5604b6f54ec1b94e64938a426eeb89fb000f99","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
