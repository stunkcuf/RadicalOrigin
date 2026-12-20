// Exact build 3073.
export const pack = Object.freeze({
  "build": 3073,
  "bytes": 8032200,
  "sha256": "067890fe2c73cfdc46fdc9490592fb898ea1f927ac5b7bc60de3a0a5bcbed911",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3073,
  "bytes": 8032208,
  "sha256": "0563c58afd11bf6ec300e4a1ae939f943491f73789b20f7cf05fca441eb187c7",
  "executableSha256": "afe6527b7166f80263a119c83999006ebad8db66869bf3d8557b8ae0e396e7fc",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
