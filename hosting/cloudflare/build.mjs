// Exact build 3052.
export const pack = Object.freeze({
  "build": 3052,
  "bytes": 7332116,
  "sha256": "e2242463015175c1923b393448b6d8fd9a7e18678d452a2978750b218bd54cb3",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3052,
  "bytes": 7332120,
  "sha256": "c280809f2d96cab4b77db14df625ffaf7e6a1cc0555706ec38e08c8e742e7d79",
  "executableSha256": "46e58337f723c883e5d07147313e7615ebcdbbec7fc0fc498bc7de63b84d2876",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
