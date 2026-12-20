// Exact build 3066.
export const pack = Object.freeze({
  "build": 3066,
  "bytes": 7418824,
  "sha256": "7d8663a62469b945217f31efd7692b87a382ada21facc59463b61341387f41ab",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3066,
  "bytes": 7418832,
  "sha256": "3092b8a61c73c6e842d421324bbf9daaf439355c91009f67f3eac5fb643ba35a",
  "executableSha256": "e50771a80fa1699525cee3b915e7a7ad4fd3ed5ce8566c178926d069e3b19c5a",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
