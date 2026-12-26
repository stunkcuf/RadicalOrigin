export const pack=Object.freeze({"build":3243,"bytes":5073128,"sha256":"801d30043f7a6dba3bc5aaa3412ff13ca259d412dba29a8a1fdd6911cbea8142","chunkBytes":65536});
export const native=Object.freeze({"build":3243,"bytes":5073140,"sha256":"86ae08ff8f888123eea360594b13d3f35084eac52b50a5bc23f761fe852ae26c","executableSha256":"4b94b46dd78788a295e78287f5bda76ca71e0d34acb68a98a11d8dd509486af2","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
