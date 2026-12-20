// Exact build 3065.
export const pack = Object.freeze({
  "build": 3065,
  "bytes": 7412396,
  "sha256": "817b6b05cf85166e96fec310549aba14cc07501bee247c983162132a6446408f",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3065,
  "bytes": 7412400,
  "sha256": "f19bebd50ad058c15a8286b3171cf510e7ded7123537e0a14c5102fa7a61434a",
  "executableSha256": "1d6ed5be589d255060ca97edd5f322d9cb65bd360b12556977047eb56275a0ef",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
