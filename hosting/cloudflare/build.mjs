// Windows channel identity and Linux exporter tail are independently pinned.
// Reconstruct the exact self-contained native export from the original engine prefix.
export const pack = Object.freeze({
  build:3027,
  bytes:6171728,
  sha256:"9a1eb782eaa899d1d3c0719bf0badedab75601838e0c6c360c70f60e4bb602c3",
  chunkBytes:720000
});
export const native = Object.freeze({
  build:3027,
  bytes:6171736,
  sha256:"3e290442b1642ab39ce6fec8848726fc5a47ecaf14ec2066e0175a20f4d0177d",
  executableSha256:"11c41ec3a4c74feeec755521c88cd63f5d80b7fc5b5990608ac3e708925df42c",
  chunkBytes:720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
