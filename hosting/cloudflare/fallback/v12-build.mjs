// Exact isolated staging pin. Do not substitute for a published channel.
export const pack = Object.freeze({
  "build": 3019,
  "bytes": 6126328,
  "sha256": "e94b2e4414e1bc0939027a537dbb56acc8be8d5dea592795c7e8c190ea571136",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3019,
  "bytes": 6129264,
  "sha256": "a9843a1de90ba078e8eef39ca7d0c133f074d03dccc81101aa4ed81e54f1bdf7",
  "executableSha256": "89d1d0a9323ed646cce4e2fd62a65092c211585283b5ab30ceee5156f6d80ee1",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-fallback-"+native.sha256;
