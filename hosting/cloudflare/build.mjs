// Windows channel identity and Linux exporter tail are independently pinned.
// Reconstruct the exact self-contained native export from the original engine prefix.
export const pack = Object.freeze({
  build:3030,
  bytes:6277540,
  sha256:"c968d0189300a84a12a08d12f5037ee5277d3f83ac37d742bea25e29cae531a3",
  chunkBytes:720000
});
export const native = Object.freeze({
  build:3030,
  bytes:6277544,
  sha256:"816c8d5111660679b40c5846853c6306b73ad340d81296598916553398822ccc",
  executableSha256:"db51450341c716ca3e36c3446bb8bd06888b3857c711f05f715b99934df59e09",
  chunkBytes:720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
