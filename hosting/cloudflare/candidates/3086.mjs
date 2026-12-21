// Exact build 3086.
export const pack = Object.freeze({
  "build": 3086,
  "bytes": 8044376,
  "sha256": "2b5a2a6b5bef63350ad9ebd9d4f28eafa8d18613eaa7cadc54f7bcdbe136039e",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3086,
  "bytes": 8044384,
  "sha256": "f8509f485426f65171592da0e6f298e472dc9423a0b9ff8debf2a144abb87b98",
  "executableSha256": "8b1037d2a3b6837aa6447f73aaa56864220657faf7bf34ea5dcc6411e055ca1e",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
