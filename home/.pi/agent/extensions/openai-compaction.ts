import { convertToLlm, type ExtensionAPI, type ExtensionContext, type SessionEntry } from "@earendil-works/pi-coding-agent"

type Item = Record<string, unknown>
const kind = "openai-native-compaction-v1"
const feature = "remote_compaction_v2"

function object(value: unknown): value is Item {
  return typeof value === "object" && value !== null && !Array.isArray(value)
}

function windowItems(value: unknown): Item[] {
  if (!Array.isArray(value) || !value.every(object)) throw new Error("Invalid OpenAI context window")
  const checkpoints = value.filter(item => item.type === "compaction")
  if (!checkpoints.length || checkpoints.some(item =>
    typeof item.encrypted_content !== "string" || !item.encrypted_content.trim()
  )) throw new Error("Missing OpenAI compaction checkpoint")
  return value
}

function backend(model: ExtensionContext["model"]) {
  if (model?.provider === "openai" && model.api === "openai-responses") return "openai"
  if (model?.provider === "openai-codex" && model.api === "openai-codex-responses") return "codex"
}

function checkpoint(branch: readonly SessionEntry[]) {
  const entry = branch.findLast(e => e.type === "compaction")
  if (!entry || !object(entry.details) || entry.details.kind !== kind) return
  return { marker: entry.summary, model: entry.details.model, output: entry.details.output }
}

function enableRemote(headers: Record<string, string | null>) {
  const key = Object.keys(headers).find(name => name.toLowerCase() === "x-codex-beta-features") ?? "x-codex-beta-features"
  const features = new Set(headers[key]?.split(",").map(s => s.trim()).filter(Boolean))
  features.add(feature)
  headers[key] = [...features].join(",")
  return headers
}

// Pi's Responses transport consumes SSE, but /responses/compact returns a single JSON window.
const compactFetch: typeof fetch = async (input, init) => {
  const request = new Request(input, init)
  const url = new URL(request.url)
  if (!url.pathname.endsWith("/responses")) throw new Error("Unexpected OpenAI Responses URL")
  url.pathname += "/compact"
  const body: unknown = await request.json()
  if (!object(body)) throw new Error("Invalid OpenAI request")
  delete body.stream
  const headers = new Headers(request.headers)
  headers.delete("content-length")
  headers.set("accept", "application/json")
  const response = await fetch(url, { method: "POST", headers, body: JSON.stringify(body), signal: request.signal })
  if (!response.ok) return response
  const result: unknown = await response.json()
  if (!object(result) || result.object !== "response.compaction") throw new Error("Invalid OpenAI compact response")
  const event = { type: "response.completed", response: { ...result, status: "completed" } }
  return new Response(`data: ${JSON.stringify(event)}\n\n`, { headers: { "content-type": "text/event-stream" } })
}

export default function (pi: ExtensionAPI) {
  pi.on("before_provider_headers", (event, ctx) => {
    if (backend(ctx.model) === "codex") enableRemote(event.headers)
  })

  pi.on("session_before_compact", async (event, ctx) => {
    const model = ctx.model
    const api = backend(model)
    if (!model || !api) return
    const { preparation, signal } = event
    const { firstKeptEntryId, tokensBefore, messagesToSummarize, turnPrefixMessages, previousSummary } = preparation
    const modelKey = `${model.provider}/${model.id}`
    try {
      const prior = checkpoint(event.branchEntries)
      if (prior && prior.model !== modelKey) throw new Error(`Resume compaction with ${prior.model}`)
      const prefix = prior ? windowItems(prior.output) : []
      const messages = convertToLlm([...messagesToSummarize, ...turnPrefixMessages])
      if (!prior && previousSummary) messages.unshift({ role: "user", content: previousSummary, timestamp: 0 })
      const instructions = [ctx.getSystemPrompt(), event.customInstructions].filter(Boolean).join("\n\n")
      const codex = api === "codex"
      let output: unknown
      const items: Item[] = []
      const result = await ctx.modelRegistry.complete(model, { messages }, {
        signal,
        transport: "sse",
        sessionId: ctx.sessionManager.getSessionId(),
        ...(codex ? { transformHeaders: enableRemote } : { fetch: compactFetch }),
        onPayload(payload: unknown) {
          if (!object(payload) || !Array.isArray(payload.input)) throw new Error("Invalid Responses input")
          const input = [...prefix, ...payload.input]
          if (!codex) return { model: model.id, input, instructions, stream: true }
          input.push({ type: "compaction_trigger" })
          return { ...payload, instructions, input, max_output_tokens: undefined }
        },
        onProviderStreamEvent(data: unknown) {
          if (!object(data)) return
          if (data.type === "response.output_item.done" && object(data.item) && data.item.type === "compaction") {
            items.push(data.item)
          }
          if (data.type === "response.completed" && object(data.response)) output = data.response.output
        },
      })
      signal.throwIfAborted()
      if (result.stopReason !== "stop") throw new Error(result.errorMessage || "Incomplete OpenAI compaction")
      const history = windowItems(codex ? items : output)
      if (codex && history.length !== 1) throw new Error("Expected one Codex checkpoint")
      return {
        compaction: {
          firstKeptEntryId,
          tokensBefore,
          summary: `OpenAI native compaction (${crypto.randomUUID()})`,
          details: { kind, model: modelKey, output: history },
          usage: result.usage,
        },
      }
    } catch (error) {
      if (!signal.aborted) ctx.ui.notify(`OpenAI compaction failed: ${error instanceof Error ? error.message : error}`, "error")
      return { cancel: true }
    }
  })

  pi.on("context", (event, ctx) => {
    if (backend(ctx.model) || !event.messages.some(m => m.role === "compactionSummary")) return
    const prior = checkpoint(ctx.sessionManager.getBranch())
    if (prior) return { messages: event.messages.filter(m => m.role !== "compactionSummary" || m.summary !== prior.marker) }
  })

  pi.on("before_provider_request", (event, ctx) => {
    const model = ctx.model
    if (!model || !backend(model)) return
    const prior = checkpoint(ctx.sessionManager.getBranch())
    if (!prior) return
    const { payload } = event
    try {
      if (prior.model !== `${model.provider}/${model.id}`) throw new Error(`Checkpoint requires ${prior.model}`)
      if (!object(payload) || !Array.isArray(payload.input)) throw new Error("Invalid Responses input")
      const index = payload.input.findIndex((item: unknown) => object(item) && item.role === "user" &&
        Array.isArray(item.content) && item.content.some((part: unknown) => object(part) &&
          typeof part.text === "string" && part.text.includes(prior.marker)))
      if (index < 0) throw new Error("OpenAI checkpoint marker missing")
      const input = payload.input.toSpliced(index, 1, ...windowItems(prior.output))
      return { ...payload, input, previous_response_id: undefined }
    } catch (error) {
      ctx.abort()
      ctx.ui.notify(error instanceof Error ? error.message : String(error), "error")
      return { input: [] }
    }
  })
}
