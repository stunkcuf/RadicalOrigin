// Windows channel identity and Linux exporter tail are independently pinned.
// Reconstruct the exact self-contained native export from the original engine prefix.
export const pack = Object.freeze({
  build:3018,
  bytes:6113528,
  sha256:"709fceb93891df553980874d429b6473ec1916e95b737a57f82d572ed9067eaa",
  chunkBytes:720000
});
export const native = Object.freeze({
  build:3018,
  bytes:6113536,
  sha256:"c61dee812f387eba75aab111f04d4a013ee88ad81779c5d06a1c798498c60e71",
  executableSha256:"7068fa90e0b0d8587387ba215cf5cba9c2a5b210cbb755807fefecaa2d2735c4",
  chunkBytes:720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
