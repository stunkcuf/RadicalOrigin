export const pack=Object.freeze({"build":3187,"bytes":4876776,"sha256":"cc77c1c44d58892851ea71c914787621e18c7654f0eb93dc7549e5bc3fcbe363","chunkBytes":65536});
export const native=Object.freeze({"build":3187,"bytes":4876788,"sha256":"e5193f686fd0b940a2cdb34445de22403c8fabef7e8408305ea7574baa0b5d4a","executableSha256":"5abab6d87bd53366df8820fa1b1c4ae7ec158747caa3e6617a947964b8a61db3","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
