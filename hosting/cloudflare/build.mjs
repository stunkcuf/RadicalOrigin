// Windows channel identity and Linux exporter tail are independently pinned.
// Reconstruct the exact self-contained native export from the original engine prefix.
export const pack = Object.freeze({
  build:3025,
  bytes:6162896,
  sha256:"73541ab0fb091b7028e265a1c8873d8a435e690f2ebc54599c28de8838c0db7d",
  chunkBytes:720000
});
export const native = Object.freeze({
  build:3025,
  bytes:6162904,
  sha256:"5d28dc453e2e03179c0a53ef0115b6d5ba38dcc46af3f70f35bfc9537e5a8129",
  executableSha256:"b3fee0c7008e20e7f7210685dc1e519a6788746d3bdc089bbe40abfd66f1e066",
  chunkBytes:720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
