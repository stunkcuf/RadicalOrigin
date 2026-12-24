export const pack=Object.freeze({"build":3189,"bytes":4886312,"sha256":"87600c1b88adbe83b5bd0f373fc6464cb7b6a7348c0c0008a648ac89ffc61bf0","chunkBytes":65536});
export const native=Object.freeze({"build":3189,"bytes":4886324,"sha256":"86fc5f8804ef6fb807cc9ac514d4eda6038d647ad2414fb8f5faa798f3e6dd99","executableSha256":"3e5df805cb3bd816242fcb45d77601af5a87a6b31d0d7fd968d22b06756b4f2c","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
