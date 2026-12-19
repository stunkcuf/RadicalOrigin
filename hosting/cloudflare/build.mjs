// Windows channel identity and Linux exporter tail are independently pinned.
// Reconstruct the exact self-contained native export from the original engine prefix.
export const pack = Object.freeze({
  build:3017,
  bytes:6107760,
  sha256:"3aeaafb079d5ac2358d2435432e95b2f5469e74ef76f0678600516c18c074fcb",
  chunkBytes:720000
});
export const native = Object.freeze({
  build:3017,
  bytes:6107768,
  sha256:"4f690540e21d9aa73536d0c5ee74bf902b597b6e458f9200b2ee529b2240d36d",
  executableSha256:"44d10670c3cf08f9a535257f96d6e55f6b24d6e85fb3f6002677614cdeab2e35",
  chunkBytes:720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
