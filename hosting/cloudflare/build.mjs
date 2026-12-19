// Windows channel identity and Linux exporter tail are independently pinned.
// Reconstruct the exact self-contained native export from the original engine prefix.
export const pack = Object.freeze({
  build:3031,
  bytes:6988208,
  sha256:"b2b49d27e8f442754d818d79de235b2b529c2cc235807ee7bddd74e0a7b24eff",
  chunkBytes:720000
});
export const native = Object.freeze({
  build:3031,
  bytes:6988216,
  sha256:"cd858790ee53330d6375473568c94c90bc0656993e977d754e473a8fc23c5fc7",
  executableSha256:"7b8ccd4f9b918412496db3445e92a329e454134c64ec9af873380ed0ace22798",
  chunkBytes:720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
