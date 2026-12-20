// Exact build 3070.
export const pack = Object.freeze({
  "build": 3070,
  "bytes": 8028856,
  "sha256": "8aad10e69dc4cfc900fe5be133fa8ec231d2cab06c315e4ed98ec4980ed8115d",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3070,
  "bytes": 8028864,
  "sha256": "7d03a09da53a40def0e76c5c4cb72059622d0a8379ca7767521da49ce58b1c2e",
  "executableSha256": "b785e31a7e3ef2aae6965f3473f73a514b2c45033f32ebb7bd645359c5f465a0",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
