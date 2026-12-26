export const pack=Object.freeze({"build":3241,"bytes":5068360,"sha256":"08d2162531713b93ee77fa9454697768e534908f685fe82cda67d439c2e3e910","chunkBytes":65536});
export const native=Object.freeze({"build":3241,"bytes":5068372,"sha256":"dee15fe403883316f5bdb27baebfd48dbc42005333f5ccdd35e0b1b58f781e0a","executableSha256":"e454a88078967956b07a6e10c9bea64539ba97761ee50c12ce3039d40f8fe513","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
