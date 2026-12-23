export const pack=Object.freeze({"build":3181,"bytes":4859752,"sha256":"01e437d3fd1aa2a5ae13409f8ab5528e3f7b885a6ed92a8be9aaa63630f18226","chunkBytes":65536});
export const native=Object.freeze({"build":3181,"bytes":4859764,"sha256":"f4cfb6a325578354ab9526b4d4eab2286e12e0e7f1c4ed20d9ca2cc874587c5c","executableSha256":"3cffceb2c753962a60c280e167e34124a42abe4e80c83c9b2937ad0c51d1023d","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
