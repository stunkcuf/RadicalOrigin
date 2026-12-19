// Windows channel identity and Linux exporter tail are independently pinned.
// Reconstruct the exact self-contained native export from the original engine prefix.
export const pack = Object.freeze({
  build:3039,
  bytes:7272876,
  sha256:"68969f912b3449823be0c8355581496d7e92983e5d90c8517fa082b9865321a6",
  chunkBytes:720000
});
export const native = Object.freeze({
  build:3039,
  bytes:7272880,
  sha256:"b63619ca5089fd1634aa947f46ebc94bc24dc4cad5518b799269fc35e52bc4a2",
  executableSha256:"010362717f05b397c308d02e3abf9ed3d58be579a77a551621e02d0bc22ec109",
  chunkBytes:720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
