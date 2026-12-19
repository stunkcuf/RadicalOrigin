// Immutable game data for a cold authority upgrade. The executable remains
// the existing pinned Godot 4.8 Linux runtime. Never overwrite a staged key.
export const pack = Object.freeze({
  build:3013,
  bytes:6082092,
  sha256:"01b59d5f63de222900053c740d9fa4adfc3e9d3d6b3a2a4e6f0818b234a45906",
  chunkBytes:720000
});
export const partCount = Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
