import { handle } from "./index.ts";

const env: Record<string, string> = {
  SUPABASE_URL: "https://project.example",
  SUPABASE_ANON_KEY: "anon-key",
  SUPABASE_SERVICE_ROLE_KEY: "backend-only",
};
const config = {
  base_url: "https://model.example/prefix/v1/",
  model: "example-model",
  api_key: "provider-only",
};
function mockFetch(
  respond: (...args: Parameters<typeof fetch>) => Response,
): typeof fetch {
  return (...args) => Promise.resolve(respond(...args));
}

function request(task = "explore") {
  return new Request("https://project.example/functions/v1/ethio-ai", {
    method: "POST",
    headers: { authorization: "Bearer account-token" },
    body: JSON.stringify({
      instructions: "Return JSON.",
      input: { task, question: "Plumber near me" },
      tools: [{ name: "search_shops" }],
      model: "other",
      baseUrl: "https://wrong.invalid",
      api_key: "user-supplied",
    }),
  });
}

Deno.test("only the config RPC receives the backend credential and only the provider gets its key", async () => {
  for (const task of ["explore", "shop", "owner", "draft"]) {
    const urls: string[] = [];
    const send = mockFetch((url, opts) => {
      const target = String(url);
      urls.push(target);
      const headers = new Headers(opts?.headers);
      const auth = headers.get("authorization");
      if (opts?.redirect !== "error") throw new Error("allows redirects");
      if (target.endsWith("/rpc/ethio_ai_config")) {
        if (
          auth !== "Bearer backend-only" ||
          headers.get("apikey") !== "backend-only" || opts?.body !== "{}"
        ) {
          throw new Error("wrong config request");
        }
        return Response.json(config);
      }
      if (target.startsWith(env.SUPABASE_URL)) {
        if (
          auth !== "Bearer account-token" ||
          headers.get("apikey") !== "anon-key"
        ) {
          throw new Error("wrong user session");
        }
        return Response.json(urls.length === 1 ? { id: "customer" } : true);
      }
      if (auth !== "Bearer provider-only" || headers.has("apikey")) {
        throw new Error("wrong provider credential");
      }
      const body = JSON.parse(String(opts?.body));
      if (
        body.model !== config.model ||
        !body.messages[0].content.includes("search_shops") ||
        /account-token|backend-only|user-supplied|provider-only/.test(
          JSON.stringify(body),
        )
      ) throw new Error("wrong payload");
      return Response.json({
        choices: [{ message: { content: '{"answer":"Yes"}' } }],
      });
    });
    const res = await handle(request(task), (k) => env[k], send);
    if (
      await res.text() !== '{"answer":"Yes"}' ||
      urls.join(" ") !==
        "https://project.example/auth/v1/user https://project.example/rest/v1/rpc/ethio_ai_config https://project.example/rest/v1/rpc/ethio_claim_ai_call https://model.example/prefix/v1/chat/completions"
    ) throw new Error("unexpected call sequence");
  }
});

Deno.test("no config lookup for invalid users and no model for exhausted quota", async () => {
  for (const status of [401, 403, 429]) {
    let calls = 0;
    const send = mockFetch(() => {
      calls++;
      if (status === 401) return new Response(null, { status: 401 });
      if (calls === 1) {
        return Response.json({ id: "abc", is_anonymous: status === 403 });
      }
      return Response.json(calls === 2 ? config : false);
    });
    const res = await handle(request(), (k) => env[k], send);
    if (
      res.status !== (status === 429 ? 429 : 401) ||
      calls !== (status === 429 ? 3 : 1)
    ) {
      throw new Error("failed to stop calls");
    }
  }
});

Deno.test("disabled, incomplete or unsafe settings stop before quota or provider", async () => {
  for (
    const data of [
      null,
      {},
      { ...config, api_key: "" },
      { ...config, model: "  " },
      ...[
        "http://example.org",
        "https://example.org?key=secret",
        "https://user:pass@example.org",
        "https://example.org/v1/models",
      ].map((base_url) => ({ ...config, base_url })),
    ]
  ) {
    let calls = 0;
    const send = mockFetch(() =>
      Response.json(++calls === 1 ? { id: "customer" } : data)
    );
    const res = await handle(request(), (k) => env[k], send);
    if (
      res.status !== 503 || calls !== 2 ||
      (await res.text()).includes("provider-only")
    ) {
      throw new Error("unsafe settings");
    }
  }
});

Deno.test("changes take effect per request and provider errors stay private", async () => {
  let model = "first";
  const send = mockFetch((url, opts) => {
    if (String(url).endsWith("/user")) return Response.json({ id: "customer" });
    if (String(url).endsWith("/ethio_ai_config")) {
      return Response.json({ ...config, model });
    }
    if (String(url).endsWith("/ethio_claim_ai_call")) {
      return Response.json(true);
    }
    if (JSON.parse(String(opts?.body)).model !== model) {
      return Response.json({});
    }
    return model === "first"
      ? new Response("provider-only", { status: 401 })
      : Response.json({
        choices: [{ message: { content: '{"answer":"second"}' } }],
      });
  });
  const first = await handle(request(), (k) => env[k], send);
  if (first.status !== 502 || (await first.text()).includes("provider-only")) {
    throw new Error("leaked provider error");
  }
  model = "second";
  const second = await handle(request(), (k) => env[k], send);
  if ((await second.json()).answer !== "second") {
    throw new Error("stale config");
  }
});
