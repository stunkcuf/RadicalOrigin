export const pack=Object.freeze({"build":3239,"bytes":5061640,"sha256":"3b610246a0a9a601e627878de1b1ded7fc0335cdb934d8d38e658a73bda3e814","chunkBytes":65536});
export const native=Object.freeze({"build":3239,"bytes":5061652,"sha256":"60e8009f9c7b464bcc3182cd4864969b8c33154760ab2fa9814c1dfc74c1d7df","executableSha256":"90d20c5bdf3248626ab10fa216d0e906744133478341497a0118d7c2c5fc3640","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
