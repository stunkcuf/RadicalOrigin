export const pack=Object.freeze({"build":3215,"bytes":4986440,"sha256":"4504b09e54c666f163045945dd60e4bfe0669530a2fdadbf72e177f1d47c4fb1","chunkBytes":65536});
export const native=Object.freeze({"build":3215,"bytes":4986452,"sha256":"ee2590454c1865713825a4feb7620f97c3b920b07fd4d8a797bdc4a9ccb69a1a","executableSha256":"776e6ed54e60de541f8d52334343a0ada92e6d860db13e9c44e7350c59aba8d3","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
