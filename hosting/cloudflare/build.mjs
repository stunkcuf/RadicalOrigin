// Exact build 3063.
export const pack = Object.freeze({
  "build": 3063,
  "bytes": 7399724,
  "sha256": "1d871b483479cf8b04a50a016b0f6c745b99c47d5dec114844e1bd613a3869e2",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3063,
  "bytes": 7399728,
  "sha256": "003a563265ee0027537a46d5eba9c1f7e2f033daf4f846626e1e749e4e0f5e08",
  "executableSha256": "d3c8f35537567431b6b0bda39047340cb4be83028d390e7d33f51e4434108d54",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
