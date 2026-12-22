export const pack=Object.freeze({"build": 3132, "bytes": 137799572, "sha256": "723215d68b733efb28a3a5cc0ca0aa08e4b7473b5ac38349bdb4d7306679a3e8", "chunkBytes": 720000});
export const native=Object.freeze({"build": 3132, "bytes": 137799584, "sha256": "4ba841845c90ac3f8618f473e565cfed89df9107fe4917917ad156d059b690b2", "executableSha256": "bc409115df23659eb95e69020f67603ac1ba6edd21d6c4b5fb032b082c28fcb6", "chunkBytes": 720000});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
