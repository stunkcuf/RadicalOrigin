// Exact build 3079.
export const pack = Object.freeze({
  "build": 3079,
  "bytes": 8035800,
  "sha256": "9f3937619b5242971ef6b2432d191bac89f91e1ba2e98b6437e42e5615d08598",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3079,
  "bytes": 8035808,
  "sha256": "945d61d5baaaa580690cb0b5445009cce101579e3d12c68d4361e5c07ffda303",
  "executableSha256": "d702fc12657a6899ce2649588afd8e4001320931c5c610756b91c86959a8eafc",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
