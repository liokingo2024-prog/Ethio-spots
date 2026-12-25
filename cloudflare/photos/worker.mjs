// Ethio-spots photo storage. Stores listing and review photos in Cloudflare R2
// and serves them back.
//
// Setup (Cloudflare dashboard, no tools needed):
//   1. R2 Object Storage -> Create bucket, name it "ethio-photos".
//   2. Workers & Pages -> Create Worker, name it "ethio-photos", deploy, then
//      Edit code and paste this whole file over the template, deploy again.
//   3. The Worker -> Settings -> Bindings -> Add -> R2 bucket:
//      variable name "PHOTOS", bucket "ethio-photos". Deploy.
//
//   POST /upload  Authorization: Bearer <Supabase access token>, body: image
//     -> 201 {"url": "https://<this worker>/photos/<user>/<id>.<ext>"}
//   GET /photos/<user>/<id>.<ext> -> the image (immutable cache)
//   DELETE /photos/<user>/<id>.<ext>  Authorization: Bearer <Supabase access token>
//     -> 204 when the token's own account uploaded that photo
//
// The Supabase URL and publishable key are public; they also ship in the web app.
const SUPABASE_URL = "https://txwjghrwbxeruhimkxcg.supabase.co";
const SUPABASE_KEY = "sb_publishable_GwNvX0MixfaIML1TBEQdSQ_ePiPDz7G";
const MAX_BYTES = 5 * 1024 * 1024;

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, content-type",
  "Access-Control-Allow-Methods": "GET, HEAD, POST, DELETE, OPTIONS",
  "Access-Control-Max-Age": "86400",
};

const json = (data, status = 200) =>
  Response.json(data, {
    status,
    headers: { ...cors, "Cache-Control": "no-store" },
  });

// Trust the bytes, not the Content-Type header, so files always match their
// extension. SVG and other markup are rejected on purpose.
export function imageType(bytes) {
  if (
    bytes.length >= 3 && bytes[0] === 0xff && bytes[1] === 0xd8 &&
    bytes[2] === 0xff
  ) {
    return { ext: "jpg", type: "image/jpeg" };
  }
  if (
    bytes.length >= 8 && bytes[0] === 0x89 && bytes[1] === 0x50 &&
    bytes[2] === 0x4e && bytes[3] === 0x47 && bytes[4] === 0x0d &&
    bytes[5] === 0x0a && bytes[6] === 0x1a && bytes[7] === 0x0a
  ) {
    return { ext: "png", type: "image/png" };
  }
  if (
    bytes.length >= 12 && bytes[0] === 0x52 && bytes[1] === 0x49 &&
    bytes[2] === 0x46 && bytes[3] === 0x46 && bytes[8] === 0x57 &&
    bytes[9] === 0x45 && bytes[10] === 0x42 && bytes[11] === 0x50
  ) {
    return { ext: "webp", type: "image/webp" };
  }
  if (
    bytes.length >= 6 && bytes[0] === 0x47 && bytes[1] === 0x49 &&
    bytes[2] === 0x46 && bytes[3] === 0x38 &&
    (bytes[4] === 0x37 || bytes[4] === 0x39) && bytes[5] === 0x61
  ) {
    return { ext: "gif", type: "image/gif" };
  }
  return null;
}

const keyPattern = /^[A-Za-z0-9-]+\/[A-Za-z0-9-]+\.(?:jpg|png|webp|gif)$/;

// Ask Supabase who owns the access token, the same way the ethio-ai function
// does. Anonymous accounts may not upload.
async function account(request) {
  const authorization = request.headers.get("authorization");
  if (!authorization?.startsWith("Bearer ")) return null;
  const response = await fetch(SUPABASE_URL + "/auth/v1/user", {
    headers: { authorization, apikey: SUPABASE_KEY },
    redirect: "error",
    signal: AbortSignal.timeout(7000),
  });
  const user = response.ok ? await response.json() : null;
  return user?.id && !user.is_anonymous ? user : null;
}

async function upload(request, env) {
  let user;
  try {
    user = await account(request);
  } catch {
    user = null;
  }
  if (!user) return json({ error: "Sign in required" }, 401);
  if (Number(request.headers.get("content-length") || 0) > MAX_BYTES) {
    return json({ error: "Photo is too large" }, 413);
  }
  const buffer = await request.arrayBuffer();
  if (buffer.byteLength > MAX_BYTES) {
    return json({ error: "Photo is too large" }, 413);
  }
  const image = imageType(new Uint8Array(buffer));
  if (!image) return json({ error: "Use a JPEG, PNG, WebP or GIF image" }, 415);
  const key = `${user.id}/${crypto.randomUUID()}.${image.ext}`;
  await env.PHOTOS.put(key, buffer, {
    httpMetadata: {
      contentType: image.type,
      cacheControl: "public, max-age=31536000, immutable",
    },
  });
  return json({ url: `${new URL(request.url).origin}/photos/${key}` }, 201);
}

async function serve(request, env, key) {
  if (!keyPattern.test(key)) return new Response("Not found", { status: 404 });
  const object = request.method === "HEAD"
    ? await env.PHOTOS.head(key)
    : await env.PHOTOS.get(key);
  if (!object) return new Response("Not found", { status: 404 });
  const headers = new Headers({
    "Cache-Control": "public, max-age=31536000, immutable",
    "X-Content-Type-Options": "nosniff",
    "Access-Control-Allow-Origin": "*",
  });
  object.writeHttpMetadata(headers);
  headers.set("etag", object.httpEtag);
  if (request.headers.get("if-none-match") === object.httpEtag) {
    return new Response(null, { status: 304, headers });
  }
  if (request.method === "HEAD") {
    return new Response(null, { status: 200, headers });
  }
  return new Response(object.body, { headers });
}

async function remove(request, env, key) {
  if (!keyPattern.test(key)) return new Response("Not found", { status: 404 });
  let user;
  try {
    user = await account(request);
  } catch {
    user = null;
  }
  if (!user) return json({ error: "Sign in required" }, 401);
  if (!key.startsWith(`${user.id}/`)) {
    return json({ error: "Not allowed" }, 403);
  }
  await env.PHOTOS.delete(key);
  return new Response(null, { status: 204, headers: cors });
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers: cors });
    }
    if (url.pathname === "/upload") {
      if (request.method !== "POST") return json({ error: "POST required" }, 405);
      return upload(request, env);
    }
    if (url.pathname.startsWith("/photos/")) {
      const method = request.method;
      if (method !== "GET" && method !== "HEAD" && method !== "DELETE") {
        return new Response("Method not allowed", { status: 405 });
      }
      let key;
      try {
        key = decodeURIComponent(url.pathname.slice("/photos/".length));
      } catch {
        return new Response("Not found", { status: 404 });
      }
      return method === "DELETE"
        ? remove(request, env, key)
        : serve(request, env, key);
    }
    return json({ error: "Not found" }, 404);
  },
};
