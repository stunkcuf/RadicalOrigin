// Exact build 3081.
export const pack = Object.freeze({
  "build": 3081,
  "bytes": 8037016,
  "sha256": "d803d2d02704496dffb7a9175aca1fa55e45a21e187f42de6269258c6a6d3783",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3081,
  "bytes": 8037024,
  "sha256": "6c3b26f2f67bc5d62e80c4ca5c2be3bcfb5c297449562c1ab30a7c5e8b0c6a45",
  "executableSha256": "e29838f86200a030b75aca53367a3ffaa6d0f632b7e79faa1ba3f2db8a2d8308",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
