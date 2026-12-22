export const pack=Object.freeze({"build":3141,"bytes":144019560,"sha256":"58e2940d1b30aa02c5e82fd423a04d4593025020e26f218ab6bd321f1543d774","chunkBytes":720000});
export const native=Object.freeze({"build":3141,"bytes":144019572,"sha256":"620612297fe6a753464823c35d6cd87e0e4ed01e850d8c7a03fb6f4baec9aa82","executableSha256":"a882074ca78971d3834c2c2629e69fab720b7f668f33ad49e5c8f0d9d1c51752","chunkBytes":720000});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
