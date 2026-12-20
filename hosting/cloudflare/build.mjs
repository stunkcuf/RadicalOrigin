// Exact build 3048.
export const pack = Object.freeze({
  "build": 3048,
  "bytes": 7317516,
  "sha256": "9feeeb90275aae170fa4f3cac1d0dc535e55a50f0b09aa8cfb454f27e7511520",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3048,
  "bytes": 7317520,
  "sha256": "b28db306079c72a18c208374af4554163651c608e61fb0050922593ce72233f5",
  "executableSha256": "da4a33f9e6748ecc1ca84d9f48cef5c84eab52263f7a876e9dc8a7900feb1860",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
