// Exact 3046 candidate.
export const pack = Object.freeze({
  "build": 3046,
  "bytes": 7308296,
  "sha256": "db044d459c032c7378e48ff5d81bd337f9d93650964dd2e85fc8d8137639d968",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3046,
  "bytes": 7308304,
  "sha256": "34942a5d7f8e2f84a2922259da4468b503aaf1001f599b1a3a4f79275f72a854",
  "executableSha256": "f49f4aa92a7cb87273fe4e19bc34e784863bb1c36d9473506e6b654c60fbddce",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
