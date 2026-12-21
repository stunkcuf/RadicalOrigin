// Exact build 3084.
export const pack = Object.freeze({
  "build": 3084,
  "bytes": 8041016,
  "sha256": "162ec4d5797d85fcbb35b4ff4e6f3622b67cbd45e0abc71e13d7d5f149142695",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3084,
  "bytes": 8041024,
  "sha256": "ad11986d9e77282340bbf6fc3998de3158aa6218290c1b3a8fb498988864b98e",
  "executableSha256": "7867bcbc163f6f94122684f29ee54b09187276832ec9bb01842f13bad75dc6e1",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
