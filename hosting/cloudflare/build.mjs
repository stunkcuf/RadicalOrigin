export const pack=Object.freeze({"build":3171,"bytes":4825544,"sha256":"ed0976ef8f638a27879c1025fe79777559fdafec439942bfec09e6e95e909029","chunkBytes":65536});
export const native=Object.freeze({"build":3171,"bytes":4825556,"sha256":"4a1eb24b479b06978cfc87452fe1b1066422f17214890aa5db7beb4dfce152e3","executableSha256":"0315f82fcaab8ef378b6d9052ad982f78f510b914063e83d549647d172b12e8d","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
