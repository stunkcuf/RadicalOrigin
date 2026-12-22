export const pack=Object.freeze({"build":3149,"bytes":4732072,"sha256":"a4dee34a535bdc5a1a37c8e57dfd4c7afa5d575ac0ff11817937b7afdf8da80a","chunkBytes":720000});
export const native=Object.freeze({"build":3149,"bytes":4732084,"sha256":"0851deba6c5bc2a8596522a4ba4705c0c2a65028825a1e92392c8df301940ef4","executableSha256":"fd59f586bbfb6990a87ff23955a40f8a58523fc1a18d01dea42faefb79ee3bba","chunkBytes":720000});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
