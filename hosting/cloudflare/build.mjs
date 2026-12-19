// Windows channel identity and Linux exporter tail are independently pinned.
// Reconstruct the exact self-contained native export from the original engine prefix.
export const pack = Object.freeze({
  build:3033,
  bytes:7258696,
  sha256:"a1784c2482492f2d907eb15a112ec9229d9459646ba49d156814a93ee413cbe9",
  chunkBytes:720000
});
export const native = Object.freeze({
  build:3033,
  bytes:7258704,
  sha256:"cd6d35224e85abe76a4143b276afcffef760c17681e9c11f3662a1a92db09b83",
  executableSha256:"a17ebb5cf788c6325b82074beff7f88734591df67745e92ab51e7cd6c7ee67ec",
  chunkBytes:720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
