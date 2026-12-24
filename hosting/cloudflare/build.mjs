export const pack=Object.freeze({"build":3203,"bytes":4932808,"sha256":"5f77154da789dade6ac032a90046b0f9df3ef27f229e9c0c5b7d971135f6c199","chunkBytes":65536});
export const native=Object.freeze({"build":3203,"bytes":4932820,"sha256":"a202d92bf6d608cb20dfc8bbb3b30df049a5510ec0fa1d645d364aa6af1ee80e","executableSha256":"d3cd1114568f06c4014b827d27b1dd275198d790f53d65e5ba8c597fa74d69cf","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
