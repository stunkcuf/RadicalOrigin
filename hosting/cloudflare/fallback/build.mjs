// Windows channel identity and Linux exporter tail are independently pinned.
// Reconstruct the exact self-contained native export from the original engine prefix.
export const pack = Object.freeze({
  build:3018,
  bytes:6113528,
  sha256:"709fceb93891df553980874d429b6473ec1916e95b737a57f82d572ed9067eaa",
  chunkBytes:720000
});
export const native = Object.freeze({
  "build": 3018,
  "bytes": 6115416,
  "sha256": "b36ba0dd8cfdba75e46f9e6e5d577cf67f24ff3e17e5b1c1a3b3375ff45fff3c",
  "executableSha256": "6453ca6bfa3c3569f1946f59f6378ce0434f4ad91df782e9302496a214c4c3d8",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-fallback-"+native.sha256;
