export const pack=Object.freeze({"build":3233,"bytes":5050248,"sha256":"58fd1d5116899c09dc91aed418a161f506f4860b210c5ba1dfac695696c44582","chunkBytes":65536});
export const native=Object.freeze({"build":3233,"bytes":5050260,"sha256":"32f071e83f65abdb6209a4fcc937f2f3cab0d687c0c037b8dbead3f41f527b20","executableSha256":"b6a361c0a9615b3ab61374b1ebc702faf475d9537cda0b6745cfc16c71e8c072","chunkBytes":65536});

export const partCount=Math.ceil(pack.bytes/pack.chunkBytes);
export function part(n){
 if(!Number.isInteger(n)||n<0||n>=partCount)throw Error("Invalid pack part");
 return {key:"client-pack-"+pack.sha256+"-"+n,bytes:Math.min(pack.chunkBytes,pack.bytes-n*pack.chunkBytes)};
}
export const checkpointKey="before-pack-"+pack.sha256;
