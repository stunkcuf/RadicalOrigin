// Contract test with an in-memory bucket. No network or Cloudflare credentials.
import assert from "node:assert/strict";
import {readFile} from "node:fs/promises";
import {readSnapshot, replaceSnapshot} from "../hosting/cloudflare/snapshot.mjs";

let file;
const bucket = {
  async get(key) {
    assert.equal(key, "eldryth/secure/v1/cold.snapshot");
    return file && {etag: file.etag, size: file.bytes.length, arrayBuffer: () => file.bytes.slice().buffer};
  },
  async put(key, bytes, {onlyIf}) {
    assert.equal(key, "eldryth/secure/v1/cold.snapshot");
    if (!file || onlyIf.etagMatches !== file.etag) return null;
    file = {etag: "second", bytes};
    return file;
  }
};
const bytes = new Uint8Array(await readFile(process.argv[2]));
await assert.rejects(readSnapshot(bucket), /established world/);
file = {bytes, etag: "first"};
const original = await readSnapshot(bucket);
assert.deepEqual(original.bytes, bytes);
await assert.rejects(replaceSnapshot(bucket, bytes, "*"), /Missing revision/);
await assert.rejects(replaceSnapshot(bucket, bytes.slice(0,-1), original.etag), /damaged/);
assert.equal(await replaceSnapshot(bucket, bytes, original.etag), "second");
await assert.rejects(replaceSnapshot(bucket, bytes, original.etag), /Stale/);
file.bytes[80] ^= 1;
await assert.rejects(readSnapshot(bucket), /damaged/);
console.log("PASS: local R2 contract, missing world, corrupt read/write and stale writer refused");
