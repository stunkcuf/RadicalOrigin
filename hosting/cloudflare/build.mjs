// Exact build 3071.
export const pack = Object.freeze({
  "build": 3071,
  "bytes": 8030248,
  "sha256": "9ded62f05efccfeb7a5171de7bf6fc188dabfa7dc3440af84b2ca9012b3d339e",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3071,
  "bytes": 8030256,
  "sha256": "ab6a100b997c332b8d9c693a6e64295df369e69a4ceddd754c448b1e5c28d59b",
  "executableSha256": "a3654f594a92353d3fcd818ca82cf4fced8ca39de949f10c6816509661163a33",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
