// Exact build 3059.
export const pack = Object.freeze({
  "build": 3059,
  "bytes": 7370456,
  "sha256": "c50ab27ace462863156938ec7a4afa5b8f020ef7e49add0e2d19c00114c87c87",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3059,
  "bytes": 7370464,
  "sha256": "0cdca9c012a76eb88132c1b74f49047d2c2de3a0d59459c0b859b1321c7a5aa2",
  "executableSha256": "fa02109413f230d858ae1c833c60085f0206779cc9a0093aad9b14c7fa275bf4",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
