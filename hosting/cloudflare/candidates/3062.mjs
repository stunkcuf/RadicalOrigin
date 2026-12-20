// Exact build 3062.
export const pack = Object.freeze({
  "build": 3062,
  "bytes": 7394560,
  "sha256": "b21676ba740f686ec139f29346264e16a192b3598302239d3df23cbf5753abaa",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3062,
  "bytes": 7394568,
  "sha256": "d96c22d1fea823545dd261edb78c12f8cca36bfe6b953d5752e172351b491cef",
  "executableSha256": "a8b201f6779c081a578988c36ed98c815d9d3998444093003a77ed9b162b6267",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
