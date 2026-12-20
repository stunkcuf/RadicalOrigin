// Exact build 3064.
export const pack = Object.freeze({
  "build": 3064,
  "bytes": 7407864,
  "sha256": "e2b7433f47b57fd52cd790e8ddfd2490cbbedef21b60f289e548cc6ec3cab5f4",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3064,
  "bytes": 7407872,
  "sha256": "2dbc2a6c8ee0fb189bc5c9e7f19155a815fee09119ea3004bace7b9c74c0a27b",
  "executableSha256": "d7abdf171ab36aa1f5b6a5b4f32de87dfa92d43873c38efc0fbd0a0c4e0c3867",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
