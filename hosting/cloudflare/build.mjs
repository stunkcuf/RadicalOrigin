// Exact build 3083.
export const pack = Object.freeze({
  "build": 3083,
  "bytes": 8039448,
  "sha256": "1388763d67d442360130369c0cd7a4fa7e286c4addb8fd8ca5aa75316abdb99f",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3083,
  "bytes": 8039456,
  "sha256": "a220c03d3aea1d9e0c48da902604e95caa82ed99329219d7cb511a1093963a05",
  "executableSha256": "60114d6df93534e159e0e5669a21ecd5e347217383d42801511a2f529e067705",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
