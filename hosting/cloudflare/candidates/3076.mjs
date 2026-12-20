// Exact build 3076.
export const pack = Object.freeze({
  "build": 3076,
  "bytes": 8034744,
  "sha256": "52b133590177da305a8b018d96ce332378003fd71eeb6231fa6f97656eb3ae49",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3076,
  "bytes": 8034752,
  "sha256": "ea2d846055f9335ce416605a6d8498433ff24b82cce7c3a1661d4a95b5cbd2eb",
  "executableSha256": "b419f61180014408691e9d7b7b614c97e6ece938b9d26c35b2d969f1156cc61e",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
