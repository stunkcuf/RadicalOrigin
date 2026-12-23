export const pack=Object.freeze({"build":3176,"bytes":4839304,"sha256":"9f7c939d4604c416091d530552eb3eb8c0af5d3dee65613d3d3643beb1820139","chunkBytes":65536});
export const native=Object.freeze({"build":3176,"bytes":4839316,"sha256":"b5b952eea801cec7ba883a429ad3a69bb76a26f047166b11517d56bb268df3c9","executableSha256":"1fbfb07e3e102aee7aa741b4d900ad7431c9ee31d6de0810dc2e26be71dad62b","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
