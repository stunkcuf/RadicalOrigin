// Exact isolated staging pin. Do not substitute for a published channel.
export const pack = Object.freeze({
  "build": 3040,
  "bytes": 7280672,
  "sha256": "3724bae3a4deafa2b0c06df121f515f9b1002a0b12c5b45fd1ebed73d31c64a1",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3040,
  "bytes": 7280680,
  "sha256": "0610a223468e25cc3cced8bc8fd4c6da4969d6f78a3b89f363dac84a604a55a2",
  "executableSha256": "93fc18310d4df0f9117f51398cddcd193fe260efb3d138e12f49217e4c6e9fa2",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
