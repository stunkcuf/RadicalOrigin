// Windows channel identity and Linux exporter tail are independently pinned.
// Reconstruct the exact self-contained native export from the original engine prefix.
export const pack = Object.freeze({
  build:3029,
  bytes:6176272,
  sha256:"4e76cc231731fe4b559b61dea4a27da37f089e1a750db65a1b2084cf5a195d0c",
  chunkBytes:720000
});
export const native = Object.freeze({
  build:3029,
  bytes:6176280,
  sha256:"3a5eae4cc5538914b6a960a6f632c0f7ba76697ce2cf1b19b54af5498e770388",
  executableSha256:"2222e071ebfbf9641f1cb423919d10f195334c9154224e6215775edef3da8e13",
  chunkBytes:720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
