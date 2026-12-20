// Exact build 3055.
export const pack = Object.freeze({
  "build": 3055,
  "bytes": 7338772,
  "sha256": "fd3c58cfa048235d08d901d202be724ba1ba9b107827f08cd340c4456a06e8c4",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3055,
  "bytes": 7338776,
  "sha256": "0f0f09f744d9bb730f3df058c457071aafbeaba75b73ef40b104c5c895b8ea4e",
  "executableSha256": "aa05c312cefdf354c224c054bae7cc4997351655d5d8d4f44e6cb075936152a7",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
