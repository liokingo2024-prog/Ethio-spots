import test from "node:test";
import assert from "node:assert/strict";
import worker, { imageType } from "./worker.mjs";

const user = { id: "6f1c2a9e-0d4b-4f4e-9a3a-0d4b4f4e9a3a" };
const png = new Uint8Array([
  0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 1, 2, 3, 4,
]);

function fakeBucket() {
  const files = new Map();
  const metadata = (file) => ({
    httpEtag: '"test-etag"',
    writeHttpMetadata(headers) {
      headers.set("content-type", file.contentType);
    },
  });
  return {
    files,
    async put(key, value, options) {
      files.set(key, {
        bytes: new Uint8Array(value),
        contentType: options.httpMetadata.contentType,
      });
    },
    async get(key) {
      const file = files.get(key);
      return file
        ? { body: new Blob([file.bytes]).stream(), ...metadata(file) }
        : null;
    },
    async head(key) {
      const file = files.get(key);
      return file ? metadata(file) : null;
    },
  };
}

// Replaces the Worker's Supabase auth call with a canned reply.
function stubAuth(t, reply) {
  const original = globalThis.fetch;
  const calls = [];
  globalThis.fetch = async (url, init) => {
    calls.push({ url: String(url), headers: init.headers });
    return new Response(JSON.stringify(reply.body), {
      status: reply.status ?? 200,
      headers: { "content-type": "application/json" },
    });
  };
  t.after(() => {
    globalThis.fetch = original;
  });
  return calls;
}

function uploadRequest(bytes, headers = {}) {
  return new Request("https://photos.example/upload", {
    method: "POST",
    headers: {
      authorization: "Bearer user-token",
      "content-type": "image/png",
      ...headers,
    },
    body: bytes,
  });
}

test("image bytes decide the stored type", () => {
  const text = (value) => new TextEncoder().encode(value);
  assert.deepEqual(imageType(png), { ext: "png", type: "image/png" });
  assert.deepEqual(imageType(new Uint8Array([0xff, 0xd8, 0xff, 0xe0])), {
    ext: "jpg",
    type: "image/jpeg",
  });
  assert.deepEqual(imageType(text("RIFF\0\0\0\0WEBPVP8 ")), {
    ext: "webp",
    type: "image/webp",
  });
  assert.deepEqual(imageType(text("GIF89a")), {
    ext: "gif",
    type: "image/gif",
  });
  assert.equal(imageType(text("GIF99a")), null);
  assert.equal(imageType(text("<svg></svg>")), null);
  assert.equal(imageType(new Uint8Array(0)), null);
});

test("preflight allows browser uploads", async () => {
  const response = await worker.fetch(
    new Request("https://photos.example/upload", { method: "OPTIONS" }),
    { PHOTOS: fakeBucket() },
  );
  assert.equal(response.status, 204);
  assert.equal(response.headers.get("access-control-allow-origin"), "*");
  assert.match(
    response.headers.get("access-control-allow-headers"),
    /authorization/,
  );
});

test("upload needs a signed-in, non-anonymous Supabase account", async (t) => {
  const store = { PHOTOS: fakeBucket() };
  const missing = await worker.fetch(
    new Request("https://photos.example/upload", {
      method: "POST",
      body: png,
    }),
    store,
  );
  assert.equal(missing.status, 401);

  const calls = stubAuth(t, { status: 401, body: { error: "bad token" } });
  const expired = await worker.fetch(uploadRequest(png), store);
  assert.equal(expired.status, 401);
  assert.equal(calls[0].url, "https://txwjghrwbxeruhimkxcg.supabase.co/auth/v1/user");
  assert.equal(calls[0].headers.authorization, "Bearer user-token");
  assert.equal(calls[0].headers.apikey, "sb_publishable_GwNvX0MixfaIML1TBEQdSQ_ePiPDz7G");
  assert.equal(store.PHOTOS.files.size, 0);
});

test("anonymous accounts cannot upload", async (t) => {
  stubAuth(t, { body: { id: user.id, is_anonymous: true } });
  const response = await worker.fetch(
    uploadRequest(png),
    { PHOTOS: fakeBucket() },
  );
  assert.equal(response.status, 401);
});

test("upload stores the photo and serves it back", async (t) => {
  stubAuth(t, { body: { id: user.id } });
  const store = { PHOTOS: fakeBucket() };
  const response = await worker.fetch(uploadRequest(png), store);
  assert.equal(response.status, 201);
  assert.equal(response.headers.get("access-control-allow-origin"), "*");
  const { url } = await response.json();
  assert.match(
    url,
    new RegExp(`^https://photos\\.example/photos/${user.id}/[0-9a-f-]{36}\\.png$`),
  );
  const key = url.split("/photos/")[1];
  assert.equal(store.PHOTOS.files.get(key).contentType, "image/png");
  assert.deepEqual(store.PHOTOS.files.get(key).bytes, png);

  const image = await worker.fetch(new Request(url), store);
  assert.equal(image.status, 200);
  assert.equal(image.headers.get("content-type"), "image/png");
  assert.equal(
    image.headers.get("cache-control"),
    "public, max-age=31536000, immutable",
  );
  assert.equal(image.headers.get("x-content-type-options"), "nosniff");
  assert.equal(image.headers.get("access-control-allow-origin"), "*");
  assert.deepEqual(new Uint8Array(await image.arrayBuffer()), png);

  const cached = await worker.fetch(
    new Request(url, { headers: { "if-none-match": '"test-etag"' } }),
    store,
  );
  assert.equal(cached.status, 304);
  assert.equal(cached.body, null);

  const head = await worker.fetch(
    new Request(url, { method: "HEAD" }),
    store,
  );
  assert.equal(head.status, 200);
  assert.equal(head.headers.get("content-type"), "image/png");
});

test("upload rejects non-images and oversized files", async (t) => {
  stubAuth(t, { body: { id: user.id } });
  const store = { PHOTOS: fakeBucket() };

  const markup = await worker.fetch(
    uploadRequest(new TextEncoder().encode("<svg></svg>"), {
      "content-type": "image/svg+xml",
    }),
    store,
  );
  assert.equal(markup.status, 415);

  const big = await worker.fetch(
    uploadRequest(new Uint8Array(5 * 1024 * 1024 + 1)),
    store,
  );
  assert.equal(big.status, 413);

  const declared = await worker.fetch(
    uploadRequest(png, { "content-length": String(6 * 1024 * 1024) }),
    store,
  );
  assert.equal(declared.status, 413);
  assert.equal(store.PHOTOS.files.size, 0);
});

test("unknown routes and keys return 404", async () => {
  const store = { PHOTOS: fakeBucket() };
  const root = await worker.fetch(
    new Request("https://photos.example/"),
    store,
  );
  assert.equal(root.status, 404);
  const badKey = await worker.fetch(
    new Request("https://photos.example/photos/a/b.svg"),
    store,
  );
  assert.equal(badKey.status, 404);
  const missing = await worker.fetch(
    new Request(`https://photos.example/photos/${user.id}/missing.png`),
    store,
  );
  assert.equal(missing.status, 404);
  const missingHead = await worker.fetch(
    new Request(`https://photos.example/photos/${user.id}/missing.png`, {
      method: "HEAD",
    }),
    store,
  );
  assert.equal(missingHead.status, 404);
  const notUpload = await worker.fetch(
    new Request("https://photos.example/upload"),
    store,
  );
  assert.equal(notUpload.status, 405);
});
