// Exact build 3069.
export const pack = Object.freeze({
  "build": 3069,
  "bytes": 8026112,
  "sha256": "8b4910668c368d15d064cc8fd56fc219ce953d72a64c889c149eb2968a093d25",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3069,
  "bytes": 8026120,
  "sha256": "ed0381bc7876d5258367279f158cde6ce14a4ae96fee973a84a2a33172d7493f",
  "executableSha256": "c81e0773097ace3adda8e04cb01465e164f959a15e627dcb859b588c2c35cd1c",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
