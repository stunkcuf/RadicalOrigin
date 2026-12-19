// Immutable game data for a cold authority upgrade. The executable remains
// the existing pinned Godot 4.8 Linux runtime. Never overwrite a staged key.
export const pack = Object.freeze({
  build:3012,
  bytes:6065276,
  sha256:"5c1be2fbe6d0b23e7236ef9b101f3fa7e1eb9d09aa5a72b86055cf81da46fd85",
  chunkBytes:720000
});
export const partCount = Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
