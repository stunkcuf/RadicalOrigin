// Exact build 3056.
export const pack = Object.freeze({
  "build": 3056,
  "bytes": 7341384,
  "sha256": "d51c3c4afbc62045148404cda43f0cfdec1b4e3f0e5d8dfd82ba17ce48b075be",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3056,
  "bytes": 7341392,
  "sha256": "613cc9b822e4e14f5f3806e9b850f72c1093bc06fca33b07a27afa8c6dbbcf6e",
  "executableSha256": "38bb646bd029ab8c616938e7ad641531367cf8e72f4d4c090aa157f61cb8928f",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
