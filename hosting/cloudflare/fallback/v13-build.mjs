// Exact build 3047.
export const pack = Object.freeze({
  "build": 3047,
  "bytes": 7317516,
  "sha256": "1ba1625d53a7ac50257d6504a53861f140eac59817f60ad434adc91fe74e0479",
  "chunkBytes": 720000
});
export const native = Object.freeze({
  "build": 3047,
  "bytes": 7317520,
  "sha256": "d3a8de63092f4d82cc6e28091b06efee1072f856e08d73d4e07677ab7bb0e4eb",
  "executableSha256": "0fdbac0ebc02b62ca477238c24f73580c23198495f395e687b4c2c2ddb77d0ca",
  "chunkBytes": 720000
});
export const partCount = Math.ceil(native.bytes/native.chunkBytes);
export function part(n) {
  if(!Number.isInteger(n) || n<0 || n>=partCount) throw Error("Invalid pack part");
  return {key:"linux-tail-"+native.sha256+"-"+n,bytes:Math.min(native.chunkBytes,native.bytes-n*native.chunkBytes)};
}
export const checkpointKey = "before-pack-"+pack.sha256;
