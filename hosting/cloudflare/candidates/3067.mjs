// Exact build 3067.
export const pack = Object.freeze({
  "build": 3067,
  "bytes": 8024512,
  "sha256": "dfa3c2c2379fa7f6a51795d507994728c3e966b40ef87871def1c190fe3df919",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3067,
  "bytes": 8024520,
  "sha256": "0957d3cc436dcc0a151cf05f8ddca1fb4543288003806272d25df8a58c3a7518",
  "executableSha256": "77312a48e54f8372cca6556ceaeaa766252a7ea1ff997b0f9d7f714b1752fd63",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
