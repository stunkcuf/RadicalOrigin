// Exact build 3061.
export const pack = Object.freeze({
  "build": 3061,
  "bytes": 7388764,
  "sha256": "9d41fdd75b831858fcf6a9f89e0d50f2f95a7e636ca1b5b44468cbc79ecdaf50",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3061,
  "bytes": 7388768,
  "sha256": "f5496f369dc9ae240839ed3b6f8d50ff7f15210be16672de8af4a3cb79d52cf2",
  "executableSha256": "2fe8c4a9c69d2c05c4854b25b390d729e36e09e869d31707b409b54b9fb29f64",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
