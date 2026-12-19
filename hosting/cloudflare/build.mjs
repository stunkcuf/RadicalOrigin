// Windows channel identity and Linux exporter tail are independently pinned.
// Reconstruct the exact self-contained native export from the original engine prefix.
export const pack = Object.freeze({
  build:3019,
  bytes:6126328,
  sha256:"e94b2e4414e1bc0939027a537dbb56acc8be8d5dea592795c7e8c190ea571136",
  chunkBytes:720000
});
export const native = Object.freeze({
  build:3019,
  bytes:6126336,
  sha256:"023effbe4ff009a2aca8e2cc68cd8005858e237ee5d04debb96e6a4e49884c52",
  executableSha256:"e8ea6cde2efa357b57e5bb0b740fbf8d37c2b7317a78868035e3069e2ee874b0",
  chunkBytes:720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
