import { handle } from "./index.ts";

const env: Record<string, string> = {
  SUPABASE_URL: "https://project.example",
  SUPABASE_ANON_KEY: "anon-key",
  SUPABASE_SERVICE_ROLE_KEY: "backend-only",
};
const config = {
  provider: "openai",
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
          headers.get("apikey") !== "backend-only" ||
          opts?.body !== JSON.stringify({ p_task: task })
        ) {
          throw new Error("wrong config request");
        }
        return Response.json([config]);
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
      return Response.json(calls === 2 ? [config] : false);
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
      Response.json(++calls === 1 ? { id: "customer" } : [data])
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
      return Response.json([{ ...config, model }]);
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

const gemini = {
  ...config,
  provider: "gemini",
  model: "gemini-2.5-flash",
  api_key: "gemini-only",
};
const claude = {
  ...config,
  provider: "anthropic",
  model: "claude-test",
  api_key: "claude-only",
};

function gateway(
  routes: unknown[],
  respond: (url: string, opts: RequestInit) => Response,
  quota = 60,
) {
  let claims = 0;
  const send = mockFetch((url, opts) => {
    const path = String(url);
    if (path.endsWith("/user")) return Response.json({ id: "customer" });
    if (path.endsWith("/ethio_ai_config")) return Response.json(routes);
    if (path.endsWith("/ethio_claim_ai_call")) {
      return Response.json(++claims <= quota);
    }
    return respond(path, opts!);
  });
  return { send, claims: () => claims };
}

Deno.test("Gemini sends native JSON, ignores private thoughts and supports tool calls", async () => {
  const { send } = gateway([gemini], (url, opts) => {
    const headers = new Headers(opts.headers);
    const payload = JSON.parse(String(opts.body));
    if (
      url !==
        "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent" ||
      headers.get("x-goog-api-key") !== "gemini-only" ||
      headers.has("authorization") ||
      !payload.systemInstruction.parts[0].text.includes("search_shops") ||
      JSON.parse(payload.contents[0].parts[0].text).task !== "owner"
    ) throw new Error("wrong Gemini request");
    return Response.json({
      candidates: [{
        content: {
          parts: [
            { thought: true, text: "private" },
            { text: '{"toolCalls":[{"name":"search_shops","arguments":{}}]}' },
          ],
        },
      }],
    });
  });
  const res = await handle(request("owner"), (k) => env[k], send);
  if ((await res.json()).toolCalls?.[0].name !== "search_shops") {
    throw new Error("missing tool");
  }
});

Deno.test("rate limit and outage use separate provider keys and Claude returns text only", async () => {
  const seen: string[] = [];
  const { send, claims } = gateway([config, gemini, claude], (url, opts) => {
    const headers = new Headers(opts.headers);
    seen.push(new URL(url).host);
    if (seen.length === 1) return new Response("limited", { status: 429 });
    if (seen.length === 2) return new Response("offline", { status: 503 });
    const payload = JSON.parse(String(opts.body));
    if (
      url !== "https://api.anthropic.com/v1/messages" ||
      headers.get("x-api-key") !== "claude-only" ||
      headers.has("authorization") || headers.has("x-goog-api-key") ||
      !headers.has("anthropic-version") || payload.model !== claude.model ||
      !payload.system.includes("search_shops") ||
      JSON.parse(payload.messages[0].content).task !== "draft"
    ) {
      throw new Error("wrong Claude request");
    }
    return Response.json({
      content: [{ type: "thinking", thinking: "hidden" }, {
        type: "text",
        text: '{"name":"Cafe"}',
      }],
    });
  });
  const res = await handle(request("draft"), (k) => env[k], send);
  if (
    await res.text() !== '{"name":"Cafe"}' || claims() !== 3 ||
    seen.join(",") !==
      "model.example,generativelanguage.googleapis.com,api.anthropic.com"
  ) throw new Error("failover failed");
});

Deno.test("separate keys for one endpoint can fail over on timeout, never bypassing quota", async () => {
  for (const limit of [1, 2]) {
    const keys: string[] = [];
    const { send } = gateway(
      [config, { ...config, api_key: "second" }],
      (_, opts) => {
        keys.push(new Headers(opts.headers).get("authorization")!);
        if (keys.length === 1) {
          throw new DOMException("timeout", "TimeoutError");
        }
        return Response.json({
          choices: [{ message: { content: '{"answer":"OK"}' } }],
        });
      },
      limit,
    );
    const res = await handle(request(), (k) => env[k], send);
    if (
      keys.length !== limit || res.status !== (limit === 1 ? 429 : 200) ||
      (limit === 2 && keys[1] !== "Bearer second")
    ) throw new Error("wrong key or limit");
  }
});

Deno.test("reasoning blocks before the JSON answer are ignored", async () => {
  const { send } = gateway([config], () =>
    Response.json({
      choices: [{
        message: {
          content:
            '<think>The user said hi.\n{"answer":"draft"}\n</think>\n\n{"answer":"pong"}',
        },
      }],
    })
  );
  const res = await handle(request(), (k) => env[k], send);
  if (await res.text() !== '{"answer":"pong"}') {
    throw new Error("reasoning leaked into reply");
  }
});

Deno.test("plain prose replies become chat answers but not drafts", async () => {
  const { send } = gateway([config], () =>
    Response.json({
      choices: [
        { message: { content: "I couldn’t find a plumber nearby." } },
      ],
    })
  );
  const chat = await handle(request("explore"), (k) => env[k], send);
  const body = await chat.json();
  if (
    chat.status !== 200 ||
    body.answer !== "I couldn’t find a plumber nearby."
  ) throw new Error("prose answer lost");
  const draft = await handle(request("draft"), (k) => env[k], send);
  if (draft.status !== 502) throw new Error("prose accepted as draft");
});

Deno.test("JSON wrapped in surrounding prose is extracted", async () => {
  const { send } = gateway([config], () =>
    Response.json({
      choices: [{
        message: {
          content: 'Here you go: {"answer":"Yes","shopIds":[]} hope it helps',
        },
      }],
    })
  );
  const res = await handle(request(), (k) => env[k], send);
  const body = await res.json();
  if (res.status !== 200 || body.answer !== "Yes") {
    throw new Error("JSON not extracted");
  }
});

Deno.test("prose promise is retried once for tools or final JSON", async () => {
  let calls = 0;
  const { send, claims } = gateway([config], (_, opts) => {
    calls++;
    const payload = JSON.parse(String(opts.body));
    if (calls === 1) {
      return Response.json({
        choices: [{ message: { content: "I'll check that for you." } }],
      });
    }
    if (!payload.messages[0].content.includes("plain text, not JSON")) {
      throw new Error("missing retry instruction");
    }
    return Response.json({
      choices: [{
        message: {
          content:
            '{"toolCalls":[{"name":"search_shops","arguments":{"query":"repair"}}]}',
        },
      }],
    });
  });
  const res = await handle(request(), (k) => env[k], send);
  const body = await res.json();
  if (
    res.status !== 200 || body.toolCalls?.[0]?.name !== "search_shops" ||
    calls !== 2 || claims() !== 1
  ) throw new Error("prose retry failed");
});

Deno.test("stop after three attempts, on refusals, or on invalid responses", async () => {
  for (const status of [200, 400, 403, 503]) {
    const { send, claims } = gateway(
      [config, gemini, claude, config],
      () => Response.json({ error: "blocked" }, { status }),
    );
    const res = await handle(request(), (k) => env[k], send);
    if (res.status !== 502 || claims() !== (status === 503 ? 3 : 1)) {
      throw new Error("unexpected retry");
    }
  }
});
