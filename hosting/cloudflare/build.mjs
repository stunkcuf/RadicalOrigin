export const pack=Object.freeze({"build":3184,"bytes":4868072,"sha256":"8abf52ec55f0df4592782f433355eade961b8be67d6d90cc9ba4cf429b25cfe5","chunkBytes":65536});
export const native=Object.freeze({"build":3184,"bytes":4868084,"sha256":"b6adabf75da5e23895cf246530f815ab28293e7a396347927fb7e558cd189146","executableSha256":"5ad6882279ab398b3fe3d68c802a4fb640572fa8e1c1f44ab9315f4ff86b2bf8","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
