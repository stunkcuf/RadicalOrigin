// Internal R2 binding only. No public fetch handler, address, key or create path.
// An operator must seed the private bucket with a known-good cold backup.
const KEY = "eldryth/secure/v1/cold.snapshot";
const HEADER = 74;
const MAX = HEADER + 8 * 1024 * 1024;

async function verify(bytes) {
  if (!(bytes instanceof Uint8Array) || bytes.length <= HEADER || bytes.length > MAX)
    throw new Error("Invalid snapshot size");
  const digest = await crypto.subtle.digest("SHA-256", bytes.subarray(HEADER));
  const hex = Array.from(new Uint8Array(digest), n => n.toString(16).padStart(2, "0")).join("");
  if (new TextDecoder().decode(bytes.subarray(0, HEADER)) !== "ELDRYTH1 " + hex + "\n")
    throw new Error("Snapshot damaged");
}

export async function readSnapshot(bucket) {
  const file = await bucket.get(KEY);
  if (!file || file.size > MAX) throw new Error("Restore the established world");
  const bytes = new Uint8Array(await file.arrayBuffer());
  await verify(bytes);
  return {bytes, etag: file.etag};
}

export async function replaceSnapshot(bucket, bytes, etag) {
  if (!etag || typeof etag !== "string" || etag.includes("*")) throw new Error("Missing revision");
  const copy = new Uint8Array(bytes);
  await verify(copy);
  const result = await bucket.put(KEY, copy, {onlyIf: {etagMatches: etag}});
  if (!result) throw new Error("Stale revision");
  return result.etag;
}
