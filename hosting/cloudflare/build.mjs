export const pack=Object.freeze({"build":3190,"bytes":4889768,"sha256":"4add0153384a21503994ab1e1fb7e8dfc20c88d0d86b67be252d21a790ba8080","chunkBytes":65536});
export const native=Object.freeze({"build":3190,"bytes":4889780,"sha256":"f857ed193e4612cb15b26e51dfda065d80715ebe87160ec37adad7722a63aaf1","executableSha256":"d650b2329fd6902922e5afc535270a2b1ca7348176151a03e7bfdd34e33fc437","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
