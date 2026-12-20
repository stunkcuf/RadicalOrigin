// Exact build 3068.
export const pack = Object.freeze({
  "build": 3068,
  "bytes": 8025552,
  "sha256": "a6267bb79792d9c374b960f33ed3adfb2d0a29de2f3d5ca66cb72d9bdb1248a6",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3068,
  "bytes": 8025560,
  "sha256": "b12cda5643547633000c332f45128b9137d0ba4a0e18888893c3f98a652afd0b",
  "executableSha256": "da54012e2951f40ef12db3dd1dc07014390a58ca9e59c4f84bfcc524cdf2f169",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
