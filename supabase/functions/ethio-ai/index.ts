// Auth and quota use the caller's session. Only the fixed config RPC
// receives the backend credential. Never forward that credential to a model.
const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, apikey, x-client-info, content-type, x-supabase-api-version, x-region",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (data: unknown, status = 200) =>
  Response.json(data, { status, headers: cors });

function validBase(base: string): boolean {
  if (!URL.canParse(base) || /[\s\\?#]/.test(base)) return false;
  const url = new URL(base);
  return url.protocol === "https:" && !url.username && !url.password &&
    !/\/(chat\/completions|models)\/*$/.test(url.pathname);
}

type Route = {
  provider: "openai" | "gemini" | "anthropic";
  model: string;
  base_url: string;
  api_key: string;
};

function validRoute(value: unknown): value is Route {
  const route = value as Partial<Route> | null;
  if (
    !route || typeof route.api_key !== "string" ||
    !/^[!-~]+$/.test(route.api_key) ||
    typeof route.model !== "string" || !route.model.trim()
  ) return false;
  switch (route.provider) {
    case "openai":
      return typeof route.base_url === "string" && validBase(route.base_url);
    case "gemini":
      return /^[a-zA-Z0-9][a-zA-Z0-9_.-]*$/.test(route.model);
    case "anthropic":
      return true;
    default:
      return false;
  }
}

// Native API keys are only sent to their official hosts. OpenAI-compatible
// gateways use the administrator's HTTPS prefix and never follow redirects.
function providerRequest(
  route: Route,
  instructions: string,
  input: string,
): { url: string; headers: Record<string, string>; payload: object } {
  const { model, api_key: key } = route;
  switch (route.provider) {
    case "gemini":
      return {
        url: "https://generativelanguage.googleapis.com/v1beta/models/" +
          model + ":generateContent",
        headers: { "x-goog-api-key": key },
        payload: {
          systemInstruction: { parts: [{ text: instructions }] },
          contents: [{ role: "user", parts: [{ text: input }] }],
          generationConfig: {
            maxOutputTokens: 1500,
            responseMimeType: "application/json",
          },
        },
      };
    case "anthropic":
      return {
        url: "https://api.anthropic.com/v1/messages",
        headers: { "x-api-key": key, "anthropic-version": "2023-06-01" },
        payload: {
          model,
          max_tokens: 1500,
          system: instructions,
          messages: [{ role: "user", content: input }],
        },
      };
    case "openai":
      return {
        url: route.base_url.replace(/\/+$/, "") + "/chat/completions",
        headers: { Authorization: "Bearer " + key },
        payload: {
          model,
          max_tokens: 1500,
          messages: [
            { role: "system", content: instructions },
            { role: "user", content: input },
          ],
        },
      };
  }
}

function parseObject(text: string): Record<string, unknown> | null {
  const cleaned = text
    .replace(/<think(?:ing)?>[\s\S]*?<\/think(?:ing)?>/gi, "")
    .replace(/[\u200b-\u200d\ufeff]/g, "")
    .trim()
    .replace(/^```(?:json)?\s*|\s*```$/gi, "");
  for (const candidate of [cleaned, outermostObject(cleaned)]) {
    if (!candidate) continue;
    try {
      const parsed = JSON.parse(candidate);
      if (parsed && typeof parsed === "object" && !Array.isArray(parsed)) {
        return parsed as Record<string, unknown>;
      }
    } catch { /* try the next shape */ }
  }
  return null;
}

function normalizeCall(call: unknown): unknown {
  if (!call || typeof call !== "object" || Array.isArray(call)) return call;
  const record = call as Record<string, unknown>;
  if (typeof record.arguments === "string") {
    const parsed = parseObject(record.arguments);
    if (parsed) return { ...record, arguments: parsed };
  }
  return record;
}

function normalizeToolCalls(value: Record<string, unknown>) {
  const calls = value.toolCalls;
  if (Array.isArray(calls)) {
    return { ...value, toolCalls: calls.map(normalizeCall) };
  }
  if (typeof calls === "string") {
    try {
      const parsed = JSON.parse(calls);
      if (Array.isArray(parsed)) {
        return { ...value, toolCalls: parsed.map(normalizeCall) };
      }
    } catch { /* leave untouched */ }
  }
  return value;
}

// Some models nest the real reply inside the answer text. Unwrap a few levels.
function unwrapAnswer(value: Record<string, unknown>) {
  let current = value;
  for (let depth = 0; depth < 3; depth++) {
    const answer = current.answer;
    if (typeof answer !== "string") break;
    const trimmed = answer.trim();
    if (!trimmed.startsWith("{") || !trimmed.endsWith("}")) break;
    const inner = parseObject(trimmed);
    if (
      !inner ||
      !("toolCalls" in inner || "answer" in inner || "shopIds" in inner)
    ) break;
    current = inner;
  }
  return normalizeToolCalls(current);
}

async function readReply(
  provider: Route["provider"],
  response: Response,
  allowProseAnswer: boolean,
): Promise<{ data: unknown; prose: boolean }> {
  const data = await response.json();
  let text: string;
  switch (provider) {
    case "gemini":
      text = data.candidates[0].content.parts
        .filter((part: { thought?: boolean }) => !part.thought)
        .map((part: { text?: string }) => part.text).join("");
      break;
    case "anthropic":
      text = data.content.filter((part: { type: string }) =>
        part.type === "text"
      )
        .map((part: { text: string }) => part.text).join("");
      break;
    case "openai":
      text = data.choices[0].message.content;
      break;
  }
  if (typeof text !== "string") throw new Error("Invalid model response");
  const cleaned = text
    .replace(/<think(?:ing)?>[\s\S]*?<\/think(?:ing)?>/gi, "")
    .replace(/[\u200b-\u200d\ufeff]/g, "")
    .trim()
    .replace(/^```(?:json)?\s*|\s*```$/gi, "");
  const parsed = parseObject(cleaned);
  if (parsed) {
    const result = unwrapAnswer(parsed);
    const calls = result.toolCalls;
    const answer = result.answer;
    if (
      (Array.isArray(calls) && calls.length > 0) ||
      (typeof answer === "string" && answer.trim())
    ) {
      return { data: result, prose: false };
    }
  }
  // Never surface raw JSON as the chat answer; only genuine prose passes.
  if (allowProseAnswer && cleaned && !/^[[{]/.test(cleaned)) {
    return { data: { answer: cleaned.slice(0, 4000) }, prose: true };
  }
  throw new Error("Invalid model response");
}

function outermostObject(text: string): string {
  const start = text.indexOf("{");
  const end = text.lastIndexOf("}");
  return start >= 0 && end > start ? text.slice(start, end + 1) : "";
}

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
  if (!project || !apikey) return json({ error: "AI unavailable" }, 503);
  try {
    const deadline = Date.now() + 36000;
    const headers = {
      authorization,
      apikey,
      "Content-Type": "application/json",
    };
    const user = await send(project + "/auth/v1/user", {
      headers,
      redirect: "error",
      signal: AbortSignal.timeout(7000),
    });
    const account = user.ok ? await user.json() : null;
    if (!account?.id || account.is_anonymous) {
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
      !["explore", "shop", "owner", "draft"].includes(body.input?.task)
    ) {
      return json({ error: "Invalid request" }, 400);
    }
    const backend = env("SUPABASE_SERVICE_ROLE_KEY");
    if (!backend) return json({ error: "AI unavailable" }, 503);
    const settings = await send(project + "/rest/v1/rpc/ethio_ai_config", {
      method: "POST",
      headers: {
        apikey: backend,
        authorization: "Bearer " + backend,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({ p_task: body.input.task }),
      redirect: "error",
      signal: AbortSignal.timeout(8000),
    });
    const config = settings.ok ? await settings.json() : null;
    const routes: Route[] = Array.isArray(config)
      ? config.filter(validRoute).slice(0, 3)
      : [];
    if (!routes.length) return json({ error: "AI unavailable" }, 503);

    const instructions = body.instructions +
      (body.tools
        ? '\nTo use tools return JSON {"toolCalls":[{"name":"tool_name","arguments":{}}]}. Use at most five. Available tools: ' +
          JSON.stringify(body.tools)
        : "\nReturn a final JSON answer. No tool calls.");
    const input = JSON.stringify({
      ...body.input,
      toolResults: body.toolResults,
    });
    for (const [i, route] of routes.entries()) {
      if (deadline - Date.now() < 1000) break;
      // Each upstream attempt counts toward the existing per-account limit.
      const quota = await send(project + "/rest/v1/rpc/ethio_claim_ai_call", {
        method: "POST",
        headers,
        body: "{}",
        redirect: "error",
        signal: AbortSignal.timeout(4000),
      });
      if (!quota.ok) return json({ error: "Quota check failed" }, 503);
      if (await quota.json() !== true) {
        return json({ error: "Daily limit reached" }, 429);
      }

      const { url, headers: auth, payload } = providerRequest(
        route,
        instructions,
        input,
      );
      const remaining = deadline - Date.now();
      if (remaining < 1000) break;
      const timeout = Math.floor(remaining / (routes.length - i));
      let response: Response | undefined;
      try {
        response = await send(url, {
          method: "POST",
          redirect: "error",
          signal: AbortSignal.timeout(timeout),
          headers: {
            "Content-Type": "application/json",
            ...auth,
          },
          body: JSON.stringify(payload),
        });
        if (response.ok) {
          try {
            const reply = await readReply(
              route.provider,
              response,
              body.input.task !== "draft",
            );
            if (reply.prose && body.tools && deadline - Date.now() > 3000) {
              const retry = providerRequest(
                route,
                instructions +
                  "\nIMPORTANT: Your previous reply was plain text, not JSON. Never reply with a promise to check or search later. Either return toolCalls now or return the final JSON object now.",
                input,
              );
              try {
                const second = await send(retry.url, {
                  method: "POST",
                  redirect: "error",
                  signal: AbortSignal.timeout(
                    Math.min(15000, deadline - Date.now() - 500),
                  ),
                  headers: {
                    "Content-Type": "application/json",
                    ...retry.headers,
                  },
                  body: JSON.stringify(retry.payload),
                });
                if (second.ok) {
                  const parsed = await readReply(
                    route.provider,
                    second,
                    true,
                  );
                  if (!parsed.prose) return json(parsed.data);
                } else {
                  await second.body?.cancel();
                }
              } catch { /* keep the plain-text answer */ }
            }
            return json(reply.data);
          } catch (error) {
            console.error(
              "ethio-ai invalid model reply",
              route.provider,
              route.model,
              String(error),
            );
            break;
          }
        }
      } catch (error) {
        if (
          (!response && error instanceof TypeError) ||
          (error instanceof DOMException && error.name === "TimeoutError")
        ) {
          console.error(
            "ethio-ai network error",
            route.provider,
            route.model,
            String(error),
          );
          continue;
        }
        throw error;
      }
      const detail = (await response.text().catch(() => ""))
        .replaceAll(route.api_key, "[redacted]")
        .slice(0, 300);
      console.error(
        "ethio-ai provider error",
        route.provider,
        route.model,
        response.status,
        detail,
      );
      // Never replay a refused or invalid prompt against a different provider.
      if (![408, 429].includes(response.status) && response.status < 500) break;
    }
    return json({ error: "Model request failed" }, 502);
  } catch (error) {
    console.error("ethio-ai request error", String(error));
    return json({ error: "AI request failed" }, 502);
  }
}

if (import.meta.main || "EdgeRuntime" in globalThis) {
  Deno.serve((req) => handle(req));
}
