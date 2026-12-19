// Exact merged 3041 candidate.
export const pack = Object.freeze({
  "build": 3041,
  "bytes": 7288572,
  "sha256": "be5c89a383635488557c708a0b2a71dddaa7ed5ec23274e434f688ac12ee7f42",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3041,
  "bytes": 7288576,
  "sha256": "0c060c3dff06789ee2f61df9b0f2259c923719f73114e3fa9226a80fcb1f6e49",
  "executableSha256": "9d6ee1158499c74c9e10d04911334aeb8db45103fe4d63b7021f306e102a3130",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
