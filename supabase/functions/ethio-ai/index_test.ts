import { handle } from "./index.ts";

const env: Record<string, string> = {
  SUPABASE_URL: "https://project.example",
  SUPABASE_ANON_KEY: "anon-key",
  ETHIO_AI_KEY: "server-only",
  ETHIO_AI_MODEL: "example-model",
};
function request() {
  return new Request("https://project.example/functions/v1/ethio-ai", {
    method: "POST",
    headers: { authorization: "Bearer account-token" },
    body: JSON.stringify({
      instructions: "Return JSON.",
      input: { task: "explore", question: "Plumber near me" },
      tools: [{ name: "search_shops" }],
      model: "other",
      baseUrl: "https://wrong.invalid",
    }),
  });
}

Deno.test("authenticate before using model and keep auth and model credentials separate", async () => {
  const urls: string[] = [];
  const send: typeof fetch = async (url, opts) => {
    urls.push(String(url));
    const header = new Headers(opts?.headers).get("authorization");
    if (String(url).startsWith(env.SUPABASE_URL)) {
      if (header !== "Bearer account-token") throw new Error("missing session");
      return Response.json(urls.length === 1 ? { id: "customer" } : true);
    }
    if (header !== "Bearer server-only") {
      throw new Error("wrong model credential");
    }
    const body = JSON.parse(String(opts?.body));
    if (
      body.model !== env.ETHIO_AI_MODEL ||
      !body.messages[0].content.includes("search_shops") ||
      JSON.stringify(body).includes("account-token")
    ) throw new Error("wrong payload");
    return Response.json({
      choices: [{ message: { content: '{"answer":"Yes"}' } }],
    });
  };
  const res = await handle(request(), (k) => env[k], send);
  if (
    (await res.json()).answer !== "Yes" ||
    urls.join(" ") !==
      "https://project.example/auth/v1/user https://project.example/rest/v1/rpc/ethio_claim_ai_call https://api.openai.com/v1/chat/completions"
  ) throw new Error("unexpected call sequence");
});
Deno.test("unauthorized and over-quota callers never reach the model", async () => {
  for (const status of [401, 429]) {
    let calls = 0;
    const send: typeof fetch = async () => {
      calls++;
      if (status === 401) return new Response(null, { status: 401 });
      return Response.json(calls === 1 ? { id: "customer" } : false);
    };
    const res = await handle(request(), (k) => env[k], send);
    if (res.status !== status || calls !== (status === 401 ? 1 : 2)) {
      throw new Error("failed to stop calls");
    }
  }
});
