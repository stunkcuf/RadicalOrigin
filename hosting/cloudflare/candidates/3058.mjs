// Exact build 3058.
export const pack = Object.freeze({
  "build": 3058,
  "bytes": 7363484,
  "sha256": "06a972d9e5ab787c7bc400330159fa511ecb949ccefa48b270c7d3bd8ee27819",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3058,
  "bytes": 7363488,
  "sha256": "7bbe685e2949725e2c50f420071f40e10eed87eeeb74080fab06e9483fee8738",
  "executableSha256": "435856fdac5e2fb127abe2e16bd82abc00b2b603f24b97ba93e720844d93525d",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
