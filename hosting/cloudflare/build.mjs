// Windows channel identity and Linux exporter tail are independently pinned.
// Reconstruct the exact self-contained native export from the original engine prefix.
export const pack = Object.freeze({
  build:3020,
  bytes:6133004,
  sha256:"d5a418b97b933caea2f95456452b6fd39e83b5c737953383fa7ebc91aaa171c8",
  chunkBytes:720000
});
export const native = Object.freeze({
  build:3020,
  bytes:6133040,
  sha256:"cbaeccd369fae080c6553c6fab4073dc1a357c2857eaa95babbdd66512b1cd3c",
  executableSha256:"29eadc1d3e8dc2e52df2189abd55f5fe1375e2d9aa72f8625efa5dcf0a84990d",
  chunkBytes:720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
