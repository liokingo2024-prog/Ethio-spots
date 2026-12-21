// No service role. Both Auth and the quota RPC receive the caller's own JWT.
const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, apikey, x-client-info, content-type, x-supabase-api-version, x-region",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (data: unknown, status = 200) =>
  Response.json(data, { status, headers: cors });

export async function handle(
  req: Request,
  env = (key: string) => Deno.env.get(key),
  send = fetch,
) {
  if (req.method === "OPTIONS") return new Response(null, { headers: cors });
  if (req.method !== "POST") return json({ error: "POST required" }, 405);
  const authorization = req.headers.get("authorization");
  if (!authorization?.startsWith("Bearer ")) {
    return json({ error: "Sign in required" }, 401);
  }
  const project = env("SUPABASE_URL"), apikey = env("SUPABASE_ANON_KEY");
  const key = env("ETHIO_AI_KEY"), model = env("ETHIO_AI_MODEL");
  const base = env("ETHIO_AI_BASE_URL") ?? "https://api.openai.com/v1";
  if (!project || !apikey || !key || !model || !base.startsWith("https://")) {
    return json({ error: "AI not configured" }, 503);
  }
  try {
    const headers = {
      authorization,
      apikey,
      "Content-Type": "application/json",
    };
    const user = await send(project + "/auth/v1/user", {
      headers,
      redirect: "error",
    });
    if (!user.ok || (await user.json()).is_anonymous) {
      return json({ error: "Sign in required" }, 401);
    }

    const raw = await req.text();
    if (new TextEncoder().encode(raw).length > 180000) {
      return json({ error: "Request too large" }, 413);
    }
    let body;
    try {
      body = JSON.parse(raw);
    } catch {
      return json({ error: "Invalid JSON" }, 400);
    }
    if (
      typeof body?.instructions !== "string" ||
      !["explore", "shop", "owner", "draft", "test"].includes(body.input?.task)
    ) {
      return json({ error: "Invalid request" }, 400);
    }
    const quota = await send(project + "/rest/v1/rpc/ethio_claim_ai_call", {
      method: "POST",
      headers,
      body: "{}",
      redirect: "error",
    });
    if (!quota.ok) return json({ error: "Quota check failed" }, 503);
    if (await quota.json() !== true) {
      return json({ error: "Daily limit reached" }, 429);
    }
    const instructions = body.instructions +
      (body.tools
        ? '\nTo use tools return JSON {"toolCalls":[{"name":"tool_name","arguments":{}}]}. Use at most five. Available tools: ' +
          JSON.stringify(body.tools)
        : "\nReturn a final JSON answer. No tool calls.");
    const response = await send(
      base.replace(/\/+$/, "") + "/chat/completions",
      {
        method: "POST",
        redirect: "error",
        signal: AbortSignal.timeout(35000),
        headers: {
          "Content-Type": "application/json",
          Authorization: "Bearer " + key,
        },
        body: JSON.stringify({
          model,
          max_tokens: 1500,
          messages: [
            { role: "system", content: instructions },
            {
              role: "user",
              content: JSON.stringify({
                ...body.input,
                toolResults: body.toolResults,
              }),
            },
          ],
        }),
      },
    );
    if (!response.ok) return json({ error: "Model request failed" }, 502);
    const result = (await response.json()).choices[0].message.content;
    return json(
      JSON.parse(result.trim().replace(/^```(?:json)?\s*|\s*```$/gi, "")),
    );
  } catch {
    return json({ error: "AI request failed" }, 502);
  }
}

if (import.meta.main) Deno.serve((req) => handle(req));
