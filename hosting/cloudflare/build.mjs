// Exact build 3075.
export const pack = Object.freeze({
  "build": 3075,
  "bytes": 8034056,
  "sha256": "25c93eec480fb629006fbcbed767fb1370f5257d7df5c334613122a82905dbf3",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3075,
  "bytes": 8034064,
  "sha256": "7160d9a7f38981753f9bde212c84f44631d3cdb90bf7a60f201e4b36bfcd909e",
  "executableSha256": "f56873556fa50307ba477bd99c37cfe12dd1625856cad2e36f118764b08c6a01",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
