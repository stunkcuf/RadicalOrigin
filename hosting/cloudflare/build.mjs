export const pack=Object.freeze({"build":3186,"bytes":4871528,"sha256":"c099379b0831948a0c2454c550d2e7ec0c3a8f4ca9e37083d0880f7f665b99f4","chunkBytes":65536});
export const native=Object.freeze({"build":3186,"bytes":4871540,"sha256":"d06a3c1ed3f68ae9f1bc7fea304fde520c749c312e4c0c92db6331bb005e39b7","executableSha256":"2c9643d654bf2de703052a6a349760e2d59b08c00454b6673aa5ea075fd0773a","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
