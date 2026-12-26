export const pack=Object.freeze({"build":3245,"bytes":5077736,"sha256":"ac3574bf8be8448ef0904e009d6dd13a571e95fde0701b32a723adb72634e671","chunkBytes":65536});
export const native=Object.freeze({"build":3245,"bytes":5077748,"sha256":"ad82121ac67f82287e7bc0b3ddc398a2b57e1a23f9f79f5df24f8affff1b9681","executableSha256":"115011e7bdcc838ecd7589b29387ac1f2152ad712cf087bb5eb04ebbe1f21d12","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
