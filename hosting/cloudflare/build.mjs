export const pack=Object.freeze({"build":3213,"bytes":4980936,"sha256":"02edfbb0e7360bc593a716e62af5afc00b567dc1dcefde46fa35acf460b45f6c","chunkBytes":65536});
export const native=Object.freeze({"build":3213,"bytes":4980948,"sha256":"693ae0d89f9629389809b1df5642cb84cf7c0727ee3eb2027f373b87e66ab92b","executableSha256":"bcb4375d8575bd958ec713c1f266706e58fabbb1db843048ca95537a148a3c6a","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
