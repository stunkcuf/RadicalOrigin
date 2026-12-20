// Exact 3044 candidate.
export const pack = Object.freeze({
  "build": 3044,
  "bytes": 7300928,
  "sha256": "4c3b1b51ae4472825af4fda9f72c750ccb17fc7d96dabdd673e201a5336d6ac3",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3044,
  "bytes": 7300936,
  "sha256": "664d6b2bac261cbe21a89f7f870ffe797198d1aef8d9cd7cfdff9bbf75226683",
  "executableSha256": "1966ab51841d039826b8ac4ea9a67ed87bb917e7a898b36c5ae8667cb42345b2",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
