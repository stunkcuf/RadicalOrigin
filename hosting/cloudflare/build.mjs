// Exact build 3053.
export const pack = Object.freeze({
  "build": 3053,
  "bytes": 7335940,
  "sha256": "410ee79194366cb90e265b25880d24f346e16df61b37e87f647b64d984df9380",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3053,
  "bytes": 7335944,
  "sha256": "8bf6d9ea19fe80e04c9385dd935139120a6c7b1b4cc9b073e5a80b8f86fdf78c",
  "executableSha256": "5886a3eb702e738db66c4faffaa325ce88731b49101f759dbe16362b9b2d8aef",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
