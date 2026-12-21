// Exact build 3085.
export const pack = Object.freeze({
  "build": 3085,
  "bytes": 8043224,
  "sha256": "72b18caa95840c58e682098c6320d7a051bf3df10414974756d3148de525c963",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3085,
  "bytes": 8043232,
  "sha256": "3892c7ab4fce7aa27c1e6a74d41a3179e0e4bf8d0b201874ac49454c1282d547",
  "executableSha256": "6b1f7ba029aa4223ac8e115c9abebb10294feebd309954319514a18ded8e9405",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
