// Windows channel identity and Linux exporter tail are independently pinned.
// Reconstruct the exact self-contained native export from the original engine prefix.
export const pack = Object.freeze({
  build:3024,
  bytes:6153416,
  sha256:"57b338663bd1223d495333b39b184be7a0e62f1f18534e9d9eff4a065f4b14ec",
  chunkBytes:720000
});
export const native = Object.freeze({
  build:3024,
  bytes:6153424,
  sha256:"46a59f71e76db467cfbb58873da0bef1d6ac221d714e12e9c09f306c59aa9d11",
  executableSha256:"d86f4b528aa310568442fb0808118d04c58759338e3390ff19d69c18aa2e8660",
  chunkBytes:720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
