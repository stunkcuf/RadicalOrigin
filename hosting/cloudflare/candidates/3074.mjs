// Exact build 3074.
export const pack = Object.freeze({
  "build": 3074,
  "bytes": 8032856,
  "sha256": "0dc4b0ed997c4e242c1f02b02920feab1f175d87bc4a14e80a37abdd69ca22b3",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3074,
  "bytes": 8032864,
  "sha256": "deb6af4f4a4507e86fa660999ddfdd9db3187661bd10023402d5b61e6f307f4c",
  "executableSha256": "0485991472ef4949c500ec458880e4c4b27aa51e861ba99ca386a4bb43930bdc",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
