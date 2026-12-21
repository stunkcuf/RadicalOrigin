// Exact build 3087.
export const pack = Object.freeze({
  "build": 3087,
  "bytes": 8044264,
  "sha256": "97039069cab373940153d2fb04b2000d50db42f01596c68702f85ab0f486bf50",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3087,
  "bytes": 8044272,
  "sha256": "ecbe0a1d5cfc692acca23640b9efcb7eaf1b6750de61b2108ffbc0b4e4077095",
  "executableSha256": "7105b88de756e6fb8082883210f206ea88758392a29cd6f870a75257c33ba342",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
