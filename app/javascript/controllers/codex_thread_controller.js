import { Controller } from "@hotwired/stimulus"
import { createConsumer } from "@rails/actioncable"

const TRACE_ITEM_TYPES = new Set([
  "agentMessage",
  "plan",
  "reasoning",
  "commandExecution",
  "fileChange",
  "mcpToolCall",
  "dynamicToolCall",
  "collabAgentToolCall",
  "subAgentActivity",
  "webSearch",
  "imageView",
  "imageGeneration",
  "sleep",
  "enteredReviewMode",
  "exitedReviewMode"
])

export default class extends Controller {
  static values = { id: Number }
  static targets = [
    "approvals",
    "status",
    "liveTurn",
    "liveTime",
    "liveState",
    "trace",
    "traceTitle",
    "traceMeta",
    "traceItems",
    "answers",
    "diagnostics",
    "diagnosticCount",
    "diagnosticLog"
  ]

  connect() {
    this.traceItemCount = 0
    this.diagnosticEventCount = 0
    this.consumer = createConsumer()
    this.subscription = this.consumer.subscriptions.create(
      { channel: "CodexThreadChannel", id: this.idValue },
      { received: (payload) => this.receive(payload) }
    )
  }

  disconnect() {
    this.subscription?.unsubscribe()
    this.consumer?.disconnect()
  }

  receive(payload) {
    const message = payload.message || {}
    const method = message.method || "event"

    if (method.endsWith("requestApproval")) {
      this.appendApproval(message, payload.approvalId)
      this.setStatus("waiting_for_approval")
      return
    }

    if (method === "serverRequest/resolved") {
      this.removeApproval(message.params?.requestId)
      this.setStatus("running")
      return
    }

    if (method === "turn/started") {
      this.ensureLiveTurn(message)
      this.setStatus("running")
      return
    }

    if (method === "turn/completed") {
      this.completeLiveTurn(message.params?.turn || {})
      return
    }

    if (method === "item/started") {
      if (!this.upsertItem(message.params?.item || {}, true)) this.recordDiagnostic(message)
      return
    }

    if (method === "item/completed") {
      if (!this.upsertItem(message.params?.item || {}, false)) this.recordDiagnostic(message)
      return
    }

    if (method === "item/agentMessage/delta") {
      this.appendAgentDelta(message.params || {})
      return
    }

    if (method === "item/reasoning/summaryTextDelta") {
      this.appendTraceDelta(message.params || {}, "reasoning")
      return
    }

    if (method === "item/plan/delta") {
      this.appendTraceDelta(message.params || {}, "plan")
      return
    }

    if (method === "item/commandExecution/outputDelta") {
      this.appendCommandOutput(message.params || {})
      return
    }

    if (method === "item/fileChange/patchUpdated") {
      this.upsertFileChanges(message.params || {})
      return
    }

    if (method === "item/mcpToolCall/progress") {
      this.updateToolProgress(message.params || {})
      return
    }

    if (method === "turn/plan/updated") {
      this.updateStructuredPlan(message.params || {})
      return
    }

    if (method === "error") {
      this.appendTraceNotice("Codex error", message.params?.error?.message || message.params?.message || "The turn failed.")
      this.setStatus("failed")
      return
    }

    this.recordDiagnostic(message)
  }

  upsertItem(item, live) {
    if (item.type === "userMessage" || item.type === "hookPrompt" || item.type === "contextCompaction") return true
    if (!TRACE_ITEM_TYPES.has(item.type)) return false

    if (item.type === "agentMessage" && item.phase !== "commentary") {
      this.upsertAnswer(item, live)
    } else {
      this.upsertTraceItem(item, live)
    }
    return true
  }

  upsertAnswer(item, live) {
    this.ensureLiveTurn()
    let answer = this.findItem(item.id)
    if (!answer) {
      answer = this.buildAnswer(item)
      this.answersTarget.append(answer)
      this.reveal(answer)
      this.scrollTo(answer)
    }

    const output = answer.querySelector("[data-stream-output]")
    if (output) this.renderProse(output, item.text, item.renderedHtml)
    answer.classList.toggle("conversation-item--live", live)
  }

  buildAnswer(item) {
    const answer = document.createElement("article")
    answer.className = "conversation-item conversation-item--assistant conversation-item--live t-panel-slide"
    answer.dataset.itemId = item.id
    answer.dataset.itemType = "agentMessage"
    answer.dataset.open = "false"

    const header = document.createElement("header")
    header.className = "conversation-item__header"
    const mark = document.createElement("span")
    mark.className = "conversation-item__mark"
    mark.setAttribute("aria-hidden", "true")
    mark.textContent = "C"
    const identity = document.createElement("div")
    const title = document.createElement("strong")
    title.textContent = "Codex"
    const role = document.createElement("span")
    role.textContent = "Final answer"
    identity.append(title, role)
    header.append(mark, identity)

    const output = document.createElement("div")
    output.className = "prose-output"
    output.dataset.streamOutput = "true"
    this.renderProse(output, item.text, item.renderedHtml)
    answer.append(header, output)
    return answer
  }

  appendAgentDelta(params) {
    this.ensureLiveTurn()
    let item = this.findItem(params.itemId)
    if (!item) {
      item = this.buildAnswer({ id: params.itemId, text: "" })
      this.answersTarget.append(item)
      this.reveal(item)
      this.scrollTo(item)
    }
    const output = item.querySelector("[data-stream-output]")
    output.classList.add("prose-output--streaming")
    output.textContent += params.delta || ""
  }

  upsertTraceItem(item, live) {
    this.ensureLiveTurn()
    let step = this.findItem(item.id)
    if (!step) {
      step = this.buildTraceStep(item)
      this.traceItemsTarget.append(step)
      this.traceItemCount += 1
      this.updateTraceMeta()
      this.reveal(step)
      this.scrollTo(step)
    }

    this.renderTraceItem(step, item)
    step.classList.toggle("proof-event--live", live)
  }

  buildTraceStep(item) {
    const step = document.createElement("article")
    step.className = "proof-event trace-step proof-event--live t-panel-slide"
    step.dataset.itemId = item.id
    step.dataset.itemType = item.type
    step.dataset.open = "false"

    const marker = document.createElement("div")
    marker.className = "proof-event__marker"
    marker.setAttribute("aria-hidden", "true")
    const body = document.createElement("div")
    body.className = "proof-event__body"
    const header = document.createElement("header")
    const title = document.createElement("strong")
    title.dataset.itemLabel = "true"
    const state = document.createElement("span")
    state.className = "event-status"
    state.dataset.itemState = "true"
    header.append(title, state)
    body.append(header)
    step.append(marker, body)
    return step
  }

  renderTraceItem(step, item) {
    step.dataset.itemType = item.type
    step.querySelector(".proof-event__marker").textContent = this.itemMark(item)
    step.querySelector("[data-item-label]").textContent = this.itemLabel(item)
    step.querySelector("[data-item-state]").textContent = this.itemState(item)

    const body = step.querySelector(".proof-event__body")
    this.setDetail(body, this.itemDetail(item))

    if (["agentMessage", "reasoning", "plan"].includes(item.type)) {
      this.setProse(body, this.itemText(item), item.renderedHtml)
    } else if (item.type === "commandExecution") {
      this.renderCommand(body, item)
    } else if (item.type === "fileChange") {
      this.renderFileChanges(body, item.changes || [])
    } else if (["mcpToolCall", "dynamicToolCall"].includes(item.type)) {
      this.renderToolDetails(body, item)
    }
  }

  appendTraceDelta(params, type) {
    this.ensureLiveTurn()
    let step = this.findItem(params.itemId)
    if (!step) {
      step = this.buildTraceStep({ id: params.itemId, type })
      this.traceItemsTarget.append(step)
      this.traceItemCount += 1
      this.updateTraceMeta()
      this.renderTraceItem(step, { id: params.itemId, type })
      this.reveal(step)
      this.scrollTo(step)
    }
    const output = this.ensureProse(step.querySelector(".proof-event__body"))
    output.classList.add("prose-output--streaming")
    output.textContent += params.delta || ""
  }

  appendCommandOutput(params) {
    this.ensureLiveTurn()
    let step = this.findItem(params.itemId)
    if (!step) {
      step = this.buildTraceStep({ id: params.itemId, type: "commandExecution" })
      this.traceItemsTarget.append(step)
      this.traceItemCount += 1
      this.updateTraceMeta()
      this.renderTraceItem(step, { id: params.itemId, type: "commandExecution", command: "Command" })
      this.reveal(step)
      this.scrollTo(step)
    }
    this.ensureCommandOutput(step.querySelector(".proof-event__body")).textContent += params.delta || ""
  }

  upsertFileChanges(params) {
    const item = { id: params.itemId, type: "fileChange", changes: params.changes || [], status: "running" }
    this.upsertTraceItem(item, true)
  }

  updateToolProgress(params) {
    this.ensureLiveTurn()
    let step = this.findItem(params.itemId)
    if (!step) {
      step = this.buildTraceStep({ id: params.itemId, type: "mcpToolCall" })
      this.traceItemsTarget.append(step)
      this.traceItemCount += 1
      this.updateTraceMeta()
      this.renderTraceItem(step, { id: params.itemId, type: "mcpToolCall", status: "running" })
      this.reveal(step)
      this.scrollTo(step)
    }
    this.setDetail(step.querySelector(".proof-event__body"), params.message)
  }

  updateStructuredPlan(params) {
    const id = `plan-${params.turnId || "current"}`
    const text = (params.plan || [])
      .map((step) => `${step.status === "completed" ? "✓" : "·"} ${step.step}`)
      .join("\n")
    this.upsertTraceItem({ id, type: "plan", text, status: "running" }, true)
  }

  renderCommand(body, item) {
    let row = body.querySelector(".command-proof-row")
    if (!row) {
      row = document.createElement("div")
      row.className = "command-proof-row"
      row.append(document.createElement("code"), this.commandMeasures())
      body.append(row)
    }
    row.querySelector("code").textContent = item.command || "Command"
    this.updateCommandMeasures(row.querySelector(".event-measure"), item)

    if (item.aggregatedOutput) this.ensureCommandOutput(body).textContent = item.aggregatedOutput
  }

  commandMeasures() {
    const measures = document.createElement("div")
    measures.className = "event-measure"
    return measures
  }

  updateCommandMeasures(measures, item) {
    measures.replaceChildren()
    if (item.exitCode !== undefined && item.exitCode !== null) {
      const exit = document.createElement("span")
      exit.textContent = `exit ${item.exitCode}`
      measures.append(exit)
    }
    if (item.durationMs) {
      const duration = document.createElement("span")
      duration.textContent = this.duration(item.durationMs)
      measures.append(duration)
    }
  }

  ensureCommandOutput(body) {
    let output = body.querySelector(".command-output")
    if (output) return output

    const details = document.createElement("details")
    details.className = "command-output-panel"
    const summary = document.createElement("summary")
    summary.textContent = "Output"
    output = document.createElement("pre")
    output.className = "command-output"
    details.append(summary, output)
    body.append(details)
    return output
  }

  renderFileChanges(body, changes) {
    body.querySelector(".file-change-list")?.remove()
    const list = document.createElement("ul")
    list.className = "file-change-list"

    for (const change of changes) {
      const listItem = document.createElement("li")
      const row = document.createElement("div")
      row.className = "file-change-row"
      const kind = document.createElement("span")
      kind.textContent = this.humanize(change.kind || "changed")
      const path = document.createElement("code")
      path.textContent = change.path || change.filePath || "Changed file"
      const stats = document.createElement("span")
      stats.textContent = this.diffStats(change.diff)
      row.append(kind, path, stats)
      listItem.append(row)

      if (change.diff) {
        const details = document.createElement("details")
        details.className = "raw-event"
        const summary = document.createElement("summary")
        summary.textContent = "View diff"
        const diff = document.createElement("pre")
        diff.textContent = change.diff
        details.append(summary, diff)
        listItem.append(details)
      }
      list.append(listItem)
    }
    body.append(list)
  }

  renderToolDetails(body, item) {
    const payload = { arguments: item.arguments, result: item.result, error: item.error }
    const values = Object.values(payload).filter((value) => value !== undefined && value !== null)
    body.querySelector(".tool-details")?.remove()
    if (values.length === 0) return

    const details = document.createElement("details")
    details.className = "raw-event tool-details"
    const summary = document.createElement("summary")
    summary.textContent = "Tool details"
    const output = document.createElement("pre")
    output.textContent = JSON.stringify(payload, null, 2)
    details.append(summary, output)
    body.append(details)
  }

  setDetail(body, text) {
    let detail = body.querySelector(".trace-step__detail")
    if (!text) {
      detail?.remove()
      return
    }
    if (!detail) {
      detail = document.createElement("p")
      detail.className = "trace-step__detail"
      body.querySelector("header").after(detail)
    }
    detail.textContent = text
  }

  setProse(body, text, renderedHtml) {
    const output = this.ensureProse(body)
    this.renderProse(output, text, renderedHtml)
  }

  ensureProse(body) {
    let output = body.querySelector("[data-stream-output]")
    if (!output) {
      output = document.createElement("div")
      output.className = "prose-output"
      output.dataset.streamOutput = "true"
      body.append(output)
    }
    return output
  }

  renderProse(output, text, renderedHtml) {
    if (renderedHtml) {
      const template = document.createElement("template")
      template.innerHTML = renderedHtml
      output.replaceChildren(template.content.cloneNode(true))
      output.classList.remove("prose-output--streaming")
    } else {
      output.textContent = text || ""
      output.classList.add("prose-output--streaming")
    }
  }

  ensureLiveTurn(message = {}) {
    if (!this.hasLiveTurnTarget) return
    if (this.liveTurnTarget.hidden) {
      this.liveTurnTarget.hidden = false
      const emittedAt = message.emittedAtMs ? new Date(message.emittedAtMs) : new Date()
      this.liveTimeTarget.dateTime = emittedAt.toISOString()
      this.liveTimeTarget.textContent = emittedAt.toLocaleTimeString([], { hour: "2-digit", minute: "2-digit", second: "2-digit" })
    }
    this.liveStateTarget.textContent = "Running"
    this.traceTitleTarget.textContent = "Codex is working"
    this.traceTarget.classList.add("work-trace--running")
    this.traceTarget.open = true
    this.updateTraceMeta()
  }

  completeLiveTurn(turn) {
    this.ensureLiveTurn()
    const failed = turn.status === "failed"
    this.setStatus(failed ? "failed" : "idle")
    this.liveStateTarget.textContent = this.humanize(turn.status || "completed")
    this.traceTitleTarget.textContent = "Work trace"
    this.traceTarget.classList.remove("work-trace--running")
    this.updateTraceMeta(turn.durationMs)
    if (this.answersTarget.children.length > 0) this.traceTarget.open = false
  }

  updateTraceMeta(durationMs) {
    if (!this.hasTraceMetaTarget) return
    const count = this.traceItemCount
    const parts = [count === 0 ? "Starting…" : `${count} ${count === 1 ? "step" : "steps"}`]
    if (durationMs) parts.push(this.duration(durationMs))
    this.traceMetaTarget.textContent = parts.join(" · ")
  }

  appendTraceNotice(label, text) {
    const id = `notice-${Date.now()}`
    this.upsertTraceItem({ id, type: "agentMessage", phase: "commentary", text, status: label }, false)
  }

  recordDiagnostic(message) {
    if (!this.hasDiagnosticsTarget) return
    this.diagnosticEventCount += 1
    this.diagnosticsTarget.hidden = false
    this.diagnosticCountTarget.textContent = this.diagnosticEventCount

    const now = new Date(message.emittedAtMs || Date.now())
    const line = `${now.toLocaleTimeString([], { hour: "2-digit", minute: "2-digit", second: "2-digit" })}  ${message.method || "event"}`
    const lines = this.diagnosticLogTarget.textContent.split("\n").filter(Boolean)
    lines.push(line)
    this.diagnosticLogTarget.textContent = lines.slice(-60).join("\n")
  }

  appendApproval(message, approvalId) {
    if (!this.hasApprovalsTarget || !approvalId) return

    const existing = document.getElementById(`approval-${approvalId}`)
    if (existing) return

    const params = message.params || {}
    const slip = document.createElement("article")
    slip.id = `approval-${approvalId}`
    slip.className = "approval-slip t-panel-slide"
    slip.dataset.open = "false"
    slip.dataset.requestId = message.id

    const stamp = document.createElement("div")
    stamp.className = "approval-slip__stamp"
    stamp.textContent = "Approval required"

    const content = document.createElement("div")
    content.className = "approval-slip__content"
    const title = document.createElement("strong")
    title.textContent = params.reason || params.command || "Codex needs your approval"
    content.append(title)
    const detailText = params.cwd || params.grantRoot
    if (detailText) {
      const detail = document.createElement("code")
      detail.textContent = detailText
      content.append(detail)
    }

    const actions = document.createElement("div")
    actions.className = "approval-slip__actions"
    actions.append(
      this.approvalButton("Approve once", approvalId, "accept", "button button--approval"),
      this.approvalButton("Decline", approvalId, "decline", "button button--secondary")
    )

    slip.append(stamp, content, actions)
    this.approvalsTarget.append(slip)
    this.reveal(slip)
  }

  approvalButton(label, approvalId, decision, className) {
    const button = document.createElement("button")
    button.type = "button"
    button.className = className
    button.textContent = label
    button.addEventListener("click", () => this.answerApproval(button, approvalId, decision))
    return button
  }

  async answerApproval(button, approvalId, decision) {
    const slip = button.closest(".approval-slip")
    const buttons = slip.querySelectorAll("button")
    buttons.forEach((candidate) => { candidate.disabled = true })

    try {
      const response = await fetch(`/codex_threads/${this.idValue}/pending_approvals/${approvalId}`, {
        method: "PATCH",
        headers: {
          "Accept": "application/json",
          "Content-Type": "application/json",
          "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]')?.content || ""
        },
        body: JSON.stringify({ decision })
      })

      if (!response.ok) throw new Error("Approval could not be sent")

      slip.classList.add("approval-slip--resolved")
      slip.dataset.open = "false"
      window.setTimeout(() => slip.remove(), this.reducedMotion ? 0 : 350)
      this.setStatus("running")
    } catch (error) {
      buttons.forEach((candidate) => { candidate.disabled = false })
      this.appendTraceNotice("Approval failed", error.message)
    }
  }

  removeApproval(requestId) {
    if (!requestId) return
    const slip = this.approvalsTarget?.querySelector(`[data-request-id="${CSS.escape(String(requestId))}"]`)
    slip?.remove()
  }

  findItem(itemId) {
    if (!itemId) return null
    return this.element.querySelector(`[data-item-id="${CSS.escape(String(itemId))}"]`)
  }

  itemText(item) {
    if (item.type === "agentMessage" || item.type === "plan") return item.text || ""
    if (item.type === "reasoning") return (item.summary || []).join("\n")
    return ""
  }

  itemLabel(item) {
    const labels = {
      agentMessage: "Codex update",
      reasoning: "Reasoning",
      plan: "Plan",
      commandExecution: "Command",
      fileChange: "File changes",
      mcpToolCall: "Used tool",
      dynamicToolCall: "Used tool",
      collabAgentToolCall: "Delegated work",
      subAgentActivity: "Subagent",
      webSearch: "Searched the web",
      imageView: "Viewed image",
      imageGeneration: "Generated image",
      sleep: "Waiting",
      enteredReviewMode: "Entered review",
      exitedReviewMode: "Finished review"
    }
    return labels[item.type] || this.humanize(item.type || "step")
  }

  itemMark(item) {
    const marks = {
      agentMessage: "C",
      reasoning: "·",
      plan: "P",
      commandExecution: "›_",
      fileChange: "Δ",
      mcpToolCall: "↗",
      dynamicToolCall: "↗",
      collabAgentToolCall: "⇄",
      subAgentActivity: "A",
      webSearch: "⌕",
      imageView: "◫",
      imageGeneration: "✦",
      sleep: "…"
    }
    return marks[item.type] || "·"
  }

  itemDetail(item) {
    if (item.type === "mcpToolCall") return [item.server, item.tool].filter(Boolean).join(" · ")
    if (item.type === "dynamicToolCall") return [item.namespace, item.tool].filter(Boolean).join(" · ")
    if (item.type === "collabAgentToolCall") return item.prompt || this.humanize(item.tool || "collaboration")
    if (item.type === "subAgentActivity") return item.agentPath || this.humanize(item.kind || "activity")
    if (item.type === "webSearch") return item.query
    if (item.type === "imageView") return item.path
    if (item.type === "imageGeneration") return item.revisedPrompt || item.savedPath
    if (item.type === "sleep") return this.duration(item.durationMs)
    if (["enteredReviewMode", "exitedReviewMode"].includes(item.type)) return item.review
    return ""
  }

  itemState(item) {
    if (item.type === "commandExecution" && item.exitCode !== undefined && item.exitCode !== null) return `exit ${item.exitCode}`
    return this.humanize(item.status || "")
  }

  setStatus(status) {
    if (!this.hasStatusTarget) return
    this.statusTarget.className = `status-ticket status-ticket--${status.replaceAll("_", "-")}`
    this.statusTarget.textContent = status.replaceAll("_", " ").toUpperCase()
  }

  diffStats(diff = "") {
    let added = 0
    let removed = 0
    for (const line of (diff || "").split("\n")) {
      if (line.startsWith("+") && !line.startsWith("+++")) added += 1
      if (line.startsWith("-") && !line.startsWith("---")) removed += 1
    }
    return added || removed ? `+${added} −${removed}` : ""
  }

  duration(durationMs) {
    if (!durationMs) return ""
    if (durationMs < 1000) return `${durationMs}ms`
    return `${(durationMs / 1000).toFixed(1)}s`
  }

  humanize(value) {
    if (!value) return ""
    return String(value)
      .replaceAll(/([A-Z])/g, " $1")
      .replaceAll("_", " ")
      .trim()
      .replace(/^./, (character) => character.toUpperCase())
  }

  reveal(element) {
    requestAnimationFrame(() => { element.dataset.open = "true" })
  }

  scrollTo(element) {
    element.scrollIntoView({ behavior: this.reducedMotion ? "auto" : "smooth", block: "nearest" })
  }

  get reducedMotion() {
    return window.matchMedia("(prefers-reduced-motion: reduce)").matches
  }
}
