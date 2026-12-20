// Exact build 3078.
export const pack = Object.freeze({
  "build": 3078,
  "bytes": 8035864,
  "sha256": "0cc884189ea4fdabc4cd9b3114709d27e68227a353f20fd26d52590b8955d5d4",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3078,
  "bytes": 8035872,
  "sha256": "87bcd8413fdb090d1ad02d718f2e0a4bf7b8689e227811d6722d4a2cf6cddb85",
  "executableSha256": "156f07f2932be78a1770e70f0604ef4ff6f9489989340ddc939960f32aea24fd",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
