// Exact build 3051.
export const pack = Object.freeze({
  "build": 3051,
  "bytes": 7328548,
  "sha256": "32740df5f855bcb2da1a404324af4b35bef1fcaf125e27dc5b65967cc183bfd3",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3051,
  "bytes": 7328552,
  "sha256": "475a3223d8009da37e2b6d5f9d4fb53b47ff094a443b908672f101ed830631c3",
  "executableSha256": "0da81de86765bbdc61323281864549365f308e295db041af4c0ebaf5579ee842",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
