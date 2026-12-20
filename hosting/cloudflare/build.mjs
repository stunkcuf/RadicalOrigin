// Exact build 3060.
export const pack = Object.freeze({
  "build": 3060,
  "bytes": 7380524,
  "sha256": "7d53fe73d36ab79000b7059d94ad775a44dfcfac48f344a66ef5435d0a1f19c6",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3060,
  "bytes": 7380528,
  "sha256": "bc0036ab0131dd4ca7e0c0aabd4bbb6b8ba962faaf630498efdf942598e18811",
  "executableSha256": "4d4b8256c9abef9f6745f575ccdd7c9b197ba54dd6935387788adba5e6cb574e",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
