// Windows channel identity and Linux exporter tail are independently pinned.
// Reconstruct the exact self-contained native export from the original engine prefix.
export const pack = Object.freeze({
  build:3038,
  bytes:7267916,
  sha256:"33ffb54b5d8abb2a60f7d31b6ee9ae3f615115b3a0709104e7b47de544256eb6",
  chunkBytes:720000
});
export const native = Object.freeze({
  build:3038,
  bytes:7267920,
  sha256:"c9b19fc6abd5607a02b217d8a1e86b4a2ee07b0ca120186fe0b46f3003954264",
  executableSha256:"9510a96d40742776cf648dbb12b765ab12b37477ad4d8ae6be1c921e4b390a57",
  chunkBytes:720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
