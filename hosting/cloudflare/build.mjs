export const pack=Object.freeze({"build": 3130, "bytes": 137789684, "sha256": "b21478ddadc2ef2fbe72f16c62caf5640c62ac1545cdb15371be2b875b61f26f", "chunkBytes": 720000});
export const native=Object.freeze({"build": 3130, "bytes": 137789696, "sha256": "bc04227040ce8093c15c8394b4c5e8846a08b25ae2c315637d999df58141de60", "executableSha256": "e80fe0ea01e33c019f3d0212029c5a6c10ad9ed898384583b08b2ad0c122368f", "chunkBytes": 720000});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
