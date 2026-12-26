export const pack=Object.freeze({"build":3255,"bytes":5107336,"sha256":"24587db8c6bcda612de1108eadf12c95d80fc16ca167faa0326ab2c1f637f9be","chunkBytes":65536});
export const native=Object.freeze({"build":3255,"bytes":5107348,"sha256":"8054f37013321304afdc532fce532dbd7a63042677df1b653fd746e329465386","executableSha256":"3389207aca3458ff4dfc16a057333f8c6150e629caa88581ab310a20a0911f10","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
