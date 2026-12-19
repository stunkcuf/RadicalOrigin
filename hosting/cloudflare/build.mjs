// Windows channel identity and Linux exporter tail are independently pinned.
// Reconstruct the exact self-contained native export from the original engine prefix.
export const pack = Object.freeze({
  build:3016,
  bytes:6086484,
  sha256:"4efc651d35b75491cb2c8100fd79fb36851cacadbdfdde06d2fa636c4b2e4bd1",
  chunkBytes:720000
});
export const native = Object.freeze({
  build:3016,
  bytes:6086488,
  sha256:"7bb5c70ec8eaba0aa9db4e22f2d09529567cf3c4a6beb7bbd2cdffca59e1ea1e",
  executableSha256:"aeb4a71ffd793eb6fe53f0d1d1a706a808016206e2860cf900c67cd6efbe0f64",
  chunkBytes:720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
