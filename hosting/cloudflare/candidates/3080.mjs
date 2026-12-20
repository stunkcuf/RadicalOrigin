// Exact build 3080.
export const pack = Object.freeze({
  "build": 3080,
  "bytes": 8035992,
  "sha256": "5235d1f26fe5ac698ede91ccbaf1db15fd2b5f4dcfd52c8ee3515b7d33703b09",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3080,
  "bytes": 8036000,
  "sha256": "ae0bcb038595df0c7143cc160de65110ed68fbf2ff3a6faf49e280ecdcfbf735",
  "executableSha256": "b7647fc0aae123b4b000fe7d844525056b8e7171d56ac7ef3b6aa9b10e761e25",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
