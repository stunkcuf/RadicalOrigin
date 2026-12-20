// Exact build 3050.
export const pack = Object.freeze({
  "build": 3050,
  "bytes": 7328548,
  "sha256": "c183b19227d9ead15edae55a7504e1f15ce03758a56f66bc84c1993ccb0aad5d",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3050,
  "bytes": 7328552,
  "sha256": "4cea63cfb3f1988be43310e7f0251380edc44c08c4099cd8d5766efef16e02d1",
  "executableSha256": "5307ac7ab2ae4d9a3fc48d37e94632c579c57946988840d93b56f66568811a0e",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
