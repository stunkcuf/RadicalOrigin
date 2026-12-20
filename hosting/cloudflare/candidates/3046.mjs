// Exact 3046 candidate.
export const pack = Object.freeze({
  "build": 3046,
  "bytes": 7308280,
  "sha256": "bc3aabf391fe5137b2b6345931a04e18536fd377f7e79326612a12013cc1b0e5",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3046,
  "bytes": 7308288,
  "sha256": "a8157dee19d377c8cd0041ebd41e7c7b807b54a57828e8ef42fb818140a52005",
  "executableSha256": "7af9b6f574395a571c720cddeaf22005c3f5309f6b697bcbdaedbb05b068cd2d",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
