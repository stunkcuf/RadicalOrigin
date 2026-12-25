export const pack=Object.freeze({"build":3228,"bytes":5033064,"sha256":"365094dce6ea91324efccdbde4fb2b54dac77408a851e0494991c862a53d741b","chunkBytes":65536});
export const native=Object.freeze({"build":3228,"bytes":5033076,"sha256":"adc81363636bb78cce64dd0f53ad824baf4895d43a447abf812fe9830b21199f","executableSha256":"9a6a7af817a44a9952e0065231f404911a2367f31dbb67ae0354c956586a76df","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
