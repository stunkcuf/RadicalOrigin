// Windows channel identity and Linux exporter tail are independently pinned.
// Reconstruct the exact self-contained native export from the original engine prefix.
export const pack = Object.freeze({
  build:3021,
  bytes:6141180,
  sha256:"42899a2b142bd9c2b91f848c8e1465f09d94cdb232be80bc2291cd990ecac8b8",
  chunkBytes:720000
});
export const native = Object.freeze({
  build:3021,
  bytes:6141200,
  sha256:"3bfb067db74150a08f731e1a80724bb33063691b1ec0c0c6cd27a2e7524c8008",
  executableSha256:"1f80e93784468159a0e896a191a642445e518f39c8d657dc6ca8cc1cc4358a5c",
  chunkBytes:720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
