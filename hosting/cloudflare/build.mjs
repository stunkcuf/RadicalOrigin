// Exact build 3077.
export const pack = Object.freeze({
  "build": 3077,
  "bytes": 8035816,
  "sha256": "d173573a004a424da20941721eb2c6c0c8a7158469491f0fe5eec55ca92c9bbd",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3077,
  "bytes": 8035824,
  "sha256": "6d20e5429b01e8c4121c55c01cb91a6adfe7831c24d0489d156a6bd241a88dcd",
  "executableSha256": "3b9ceab83ae8933cfc236c538f3858afae60a423ebbeb9661a58a022a39c4612",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
