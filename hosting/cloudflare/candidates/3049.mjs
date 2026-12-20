// Exact build 3049.
export const pack = Object.freeze({
  "build": 3049,
  "bytes": 7321008,
  "sha256": "9d2662a82783cf13f5613673d7d04dea240ea1b48b29509b42de6d188f2955f4",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3049,
  "bytes": 7321016,
  "sha256": "570355d92c8c6a50e185ec24acc8e547b6f7a82eac6402f986d895156ea174c7",
  "executableSha256": "2d7f76417153246b47d054e2da080be50497e757ec7bcdedfbb282b927519070",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
