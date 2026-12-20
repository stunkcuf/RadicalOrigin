// Exact 3045 candidate.
export const pack = Object.freeze({
  "build": 3045,
  "bytes": 7303648,
  "sha256": "1145ab03fb947d88cd34968c6e68cbd20e8273a9f23182df20df6a13118cc616",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3045,
  "bytes": 7303656,
  "sha256": "11ccbf520ba5ec3fd1be6e05072d7a531bc116e280186ff2fb80e0572bb10665",
  "executableSha256": "fc35ed5362f3e033ba94288b920b1612c7835139794e20242dbb19f30883c9b2",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
