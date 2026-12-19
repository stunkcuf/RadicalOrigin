// Immutable game data for a cold authority upgrade. The executable remains
// the existing pinned Godot 4.8 Linux runtime. Never overwrite a staged key.
export const pack = Object.freeze({
  build:3013,
  bytes:6073496,
  sha256:"bb1518f75edead02a6f8972ad3d41786bc0c1b19777e2dffd91d59b72beb4756",
  chunkBytes:720000
});
export const partCount = Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
