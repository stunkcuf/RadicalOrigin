// Exact 3043 candidate.
export const pack = Object.freeze({
  "build": 3043,
  "bytes": 7298400,
  "sha256": "e4a71b3dd1564304c48de1ab9ddfb21ae6974faa81e49645f6a6c13b1df335ce",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3043,
  "bytes": 7298408,
  "sha256": "f41bd08f56196a05c5a004b78d37982c444569b6ee7954301faf567fc8cd263c",
  "executableSha256": "5ca5ef2fb271eca10faa765438315e9ff37aaf6f6c424c87d7d71e6d6427a255",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
