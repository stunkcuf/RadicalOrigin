// Fixed private binding. Only an authenticated upgrade can reach the shared
// authority. The game separately checks the pass and active session in Godot.
export async function admit(request, env) {
  const url = new URL(request.url);
  if (request.method !== "GET" || url.protocol !== "https:" || url.pathname !== "/" ||
      url.search || request.headers.get("Upgrade")?.toLowerCase() !== "websocket" ||
      request.headers.has("Origin")) return new Response(null, {status: 404});
  const match = /^Bearer ([a-f0-9]{64})$/.exec(request.headers.get("Authorization") ?? "");
  if (!match) return new Response(null, {status: 401});
  let allowed;
  try { allowed = JSON.parse(env.ELDRYTH_GATE_HASHES); } catch {}
  if (!Array.isArray(allowed) || !allowed.length || allowed.length > 256 ||
      !allowed.every(v => typeof v === "string" && /^[a-f0-9]{64}$/.test(v)))
    return new Response(null, {status: 503});
  const bytes = await crypto.subtle.digest("SHA-256",new TextEncoder().encode(match[1]));
  const hash = Array.from(new Uint8Array(bytes), n => n.toString(16).padStart(2,"0")).join("");
  if (!allowed.includes(hash)) return new Response(null, {status: 403});
  const headers = new Headers();
  for (const key of ["Upgrade","Connection","Sec-WebSocket-Key","Sec-WebSocket-Version","Sec-WebSocket-Protocol"]) {
    if (request.headers.has(key)) headers.set(key, request.headers.get(key));
  }
  const forward = new Request("https://eldryth.internal/", {headers, redirect: "manual"});
  return env.ELDRYTH.getByName("eldryth").fetch(forward);
}

export default {fetch: admit};

