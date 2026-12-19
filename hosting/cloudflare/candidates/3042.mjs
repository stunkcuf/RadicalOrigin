// Exact 3042 candidate.
export const pack = Object.freeze({
  "build": 3042,
  "bytes": 7292380,
  "sha256": "b938d08495068ceab9de58c2efa51838f37ff2dcf0dababf3f26a62c76b14d42",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3042,
  "bytes": 7292384,
  "sha256": "376d3a0ea3cb8a630c7f1bb12a3983eeaf4016ef30c26faf534e41f46747b22f",
  "executableSha256": "441585555d6c26e6fcf6aae65fed13c1efa129597e0f968624e229965fe3eba8",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
