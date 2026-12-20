// Exact build 3057.
export const pack = Object.freeze({
  "build": 3057,
  "bytes": 7350672,
  "sha256": "78de40a277b836c44dc1c91d329e4eff71263ed143574467ce2eed4f1f7ef0c4",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3057,
  "bytes": 7350680,
  "sha256": "f3ca799477c0da1a233308dc39ea68330c1bcc4175d0fb897f80ea294560b859",
  "executableSha256": "e2c77ba463b756593d9e065ad23fd200f58a4a05c4db09d03f46522ca19ecad9",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
