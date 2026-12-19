// Windows channel identity and Linux exporter tail are independently pinned.
// Reconstruct the exact self-contained native export from the original engine prefix.
export const pack = Object.freeze({
  build:3022,
  bytes:6147452,
  sha256:"df8f70c18735cd984d460769c139c71e8063598d82f268cdaa22d4d3171a5c84",
  chunkBytes:720000
});
export const native = Object.freeze({
  build:3022,
  bytes:6147456,
  sha256:"4b2a135b32531a166c321171b31cac4abcd1763bdd94a074c8158cf0e3db2e80",
  executableSha256:"30d396051ceeb6183147bed96676a11c1618211cbdb604a9cf1130ee02d948d0",
  chunkBytes:720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
