export const pack=Object.freeze({"build":3234,"bytes":5051624,"sha256":"ce3e9f98710200519cb31a1400b62c532faa40081715dea8cb17838dce822667","chunkBytes":65536});
export const native=Object.freeze({"build":3234,"bytes":5051636,"sha256":"c5b4882b5f264340efce340e0c2e8e0d9788165968888ad00b9b3c917c5802fa","executableSha256":"4c484d64c4965635f02c29ec3d0faaa1fa0b1e485ca17b22f695d069bd9407dd","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
