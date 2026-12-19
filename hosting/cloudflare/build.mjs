// Windows channel identity and Linux exporter tail are independently pinned.
// Reconstruct the exact self-contained native export from the original engine prefix.
export const pack = Object.freeze({
  build:3015,
  bytes:6083204,
  sha256:"5b69b11d0d573bb087ef7d10aa355279cb7c0308ddd97abe740d9b9346795cee",
  chunkBytes:720000
});
export const native = Object.freeze({
  build:3015,
  bytes:6083208,
  sha256:"22dbac2c9cefae8ee60dbe96595d6cbab2068703273f56cfb439ea183c84142e",
  executableSha256:"78d01b96cf4f7772aa2b1db63cb03125bfb02e75df3155ff389ff61226a271c6",
  chunkBytes:720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
