export const pack=Object.freeze({"build":3217,"bytes":4989448,"sha256":"a8be7343cd47d6f0625856aae4f58795cff9cdc48587d78e503c87cf3f2db571","chunkBytes":65536});
export const native=Object.freeze({"build":3217,"bytes":4989460,"sha256":"3476425fc541ab966060362d8bbe7d02b0ccfcb333533d0a70951c0a0808f3c5","executableSha256":"9991f2aef2f2f039e8e4ab8074065b57556401ae051ae40fc938a4664de63a89","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
