// Windows channel identity and Linux exporter tail are independently pinned.
// Reconstruct the exact self-contained native export from the original engine prefix.
export const pack = Object.freeze({
  build:3026,
  bytes:6165584,
  sha256:"bcd4482a2391df79353590fe60c317f7d4af7137ff93ebb0576dc4532416dcd8",
  chunkBytes:720000
});
export const native = Object.freeze({
  build:3026,
  bytes:6165592,
  sha256:"519f297e0f74b1f539b96c07890d9a784e5b1a827cce3a4809bfec7b33c5d44c",
  executableSha256:"d8089369e1c18e8b96effe9dcbe8ddd8614d247e5573613e5007da0095e26392",
  chunkBytes:720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
