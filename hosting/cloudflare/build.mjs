export const pack=Object.freeze({"build":3222,"bytes":5003656,"sha256":"81619ee78b14a6d791465dfc8d0b5435eedd780b52ef0bfe30e4437fd75a9090","chunkBytes":65536});
export const native=Object.freeze({"build":3222,"bytes":5003668,"sha256":"156478a4f89171746734d2985672e7dde831ae99c77539b17141d9e28c579bf1","executableSha256":"5221c5f9136bbcf561e1a9febc42951632f967cdba30d4ee983b2713081ed06c","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
