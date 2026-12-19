// Immutable game data for a cold authority upgrade. The executable remains
// the existing pinned Godot 4.8 Linux runtime. Never overwrite a staged key.
export const pack = Object.freeze({
  build:3015,
  bytes:6083204,
  sha256:"5b69b11d0d573bb087ef7d10aa355279cb7c0308ddd97abe740d9b9346795cee",
  chunkBytes:720000
});
export const partCount = Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
