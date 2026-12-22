export const pack=Object.freeze({"build": 3133, "bytes": 137803616, "sha256": "6845e5356b34c2644cadc440a5ef7d3ac2ad2d44741bf1e5b8a119566828035b", "chunkBytes": 720000});
export const native=Object.freeze({"build": 3133, "bytes": 137803628, "sha256": "a5d69a8300b8b9e7d8af6467fd21d8010a9d172cc1c15238b9bf57dc257d1c17", "executableSha256": "01293c566549f9df3dc96e4c3831f555eaca5866ef10d59f63ef946d66ab400a", "chunkBytes": 720000});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
