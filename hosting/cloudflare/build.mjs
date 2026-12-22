export const pack=Object.freeze({"build": 3128, "bytes": 124928424, "sha256": "0410a1920400f3436cbb0e69692ba0593b96bad4664688bb0548ab58347b55a7", "chunkBytes": 720000});
export const native=Object.freeze({"build": 3128, "bytes": 124928436, "sha256": "3224d42b0579adbd29430c7d475cc3c038d01e1df46b9cfa5fbf56bf068967f0", "executableSha256": "f9e148b100b312439b5b9d69dc21ab2e628d56768b3701792da7e9e64ed46413", "chunkBytes": 720000});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
