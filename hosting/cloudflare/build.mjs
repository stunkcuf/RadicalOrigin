// Windows channel identity and Linux exporter tail are independently pinned.
// Reconstruct the exact self-contained native export from the original engine prefix.
export const pack = Object.freeze({
  build:3032,
  bytes:7252564,
  sha256:"54bf13975dc201733e5a9deb1011ea74ed6c224b13c549df51ed52cb2d4d1e63",
  chunkBytes:720000
});
export const native = Object.freeze({
  build:3032,
  bytes:7252568,
  sha256:"76cdd22e6c757eac85daa1dc1c1ba859d17347e9ba9562acf87e5aa2dfcc7482",
  executableSha256:"7b0b224467412ba6f7d3d010e14b532f3c14fd12fcc2794bb229d9593395c902",
  chunkBytes:720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
