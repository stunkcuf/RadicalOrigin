// Exact build 3082.
export const pack = Object.freeze({
  "build": 3082,
  "bytes": 8037320,
  "sha256": "a0284ef1734585237bd5bbb57f9193fe84f651afcff5965d6a7e1e22614db751",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3082,
  "bytes": 8037328,
  "sha256": "432958068dfe210a889031dff50efe77ed3acce3fcc3e78b28b37830d409645e",
  "executableSha256": "3b12a7d3bbfc369efc3767eb305f91bbb270e572f9806ffea311c1812ca75178",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
