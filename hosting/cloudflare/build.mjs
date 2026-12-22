export const pack=Object.freeze({"build":3148,"bytes":4727544,"sha256":"8d64b7b0c9cb83eb7561da6e5d36efaddbac2952144110134fc164906b40b2b1","chunkBytes":720000});
export const native=Object.freeze({"build":3148,"bytes":4727556,"sha256":"e6ddf19bcbf3671b1c3218c4a4fe4b152dc3aca39bbf78fd854f118e4ef3d023","executableSha256":"3e5817526fb8b5fb53ddfe3d430f5e5fb95eec93e160086292eba176f5c851e6","chunkBytes":720000});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
