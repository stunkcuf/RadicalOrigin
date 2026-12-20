// Exact build 3072.
export const pack = Object.freeze({
  "build": 3072,
  "bytes": 8031272,
  "sha256": "16d83ae9fb0566b5e65c164623c55b3f80705ac4247c407751dcfdbf2570666f",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3072,
  "bytes": 8031280,
  "sha256": "f0cdebd77b652bbcc52869c40e1188b3cd42309d550cd9b4bd63333e8b51b4d0",
  "executableSha256": "5f3526f7e7a0a8e404a6a36a613146d1e670c09a0afa27002159cf73675a7f1b",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
