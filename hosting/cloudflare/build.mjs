// Windows channel identity and Linux exporter tail are independently pinned.
// Reconstruct the exact self-contained native export from the original engine prefix.
export const pack = Object.freeze({
  build:3023,
  bytes:6153448,
  sha256:"7d7778c8cc251b25664f0760983ea0add885b73f2684ce7b416aa1dcfa29ca13",
  chunkBytes:720000
});
export const native = Object.freeze({
  build:3023,
  bytes:6153456,
  sha256:"a9f1006bcab74ca888f560ddd59f5828ad454b461df3e0aab2804a59dad576b0",
  executableSha256:"90e0bf158b110adeb9277997c5e03daaec82ca0577510862057dacb1641a7335",
  chunkBytes:720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
