// Exact build 3054.
export const pack = Object.freeze({
  "build": 3054,
  "bytes": 7337460,
  "sha256": "987cb0679e7d693ab1adde53202f670cb1b1669d12f7547de1bf5814602d2db0",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3054,
  "bytes": 7337464,
  "sha256": "08a38e2e878e18ada579936f3bc03468ee61bf107e06be86b05759d1949ab1d6",
  "executableSha256": "0b7e530ef6b940a8ef7e13137d21cbe1b4507b005b8a60d2f7a636ce8e3b6600",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
