module CodexThreadsHelper
  NON_TRACE_ITEM_TYPES = %w[userMessage hookPrompt contextCompaction].freeze

  def render_codex_markdown(text)
    MarkdownRenderer.render(text)
  end

  def codex_item_text(item)
    case item["type"]
    when "userMessage"
      Array(item["content"]).filter_map { |content| content["text"] if content["type"] == "text" }.join("\n")
    when "agentMessage", "plan"
      item["text"]
    when "reasoning"
      Array(item["summary"]).join("\n")
    end
  end

  def codex_conversation_items(turn)
    items = Array(turn["items"])
    final_ids = codex_final_items(turn).pluck("id")

    items.select do |item|
      item["type"] == "userMessage" || final_ids.include?(item["id"])
    end
  end

  def codex_trace_items(turn, persisted_items: [])
    final_ids = codex_final_items(turn).pluck("id")
    items = (Array(turn["items"]) + persisted_items).index_by { |item| item["id"] }.values

    items.reject do |item|
      NON_TRACE_ITEM_TYPES.include?(item["type"]) || final_ids.include?(item["id"])
    end
  end

  def codex_final_items(turn)
    messages = Array(turn["items"]).select { |item| item["type"] == "agentMessage" }
    explicit = messages.select { |item| item["phase"] == "final_answer" }
    return explicit if explicit.any?

    [ messages.reject { |item| item["phase"] == "commentary" }.last ].compact
  end

  def codex_item_label(item)
    return "Codex update" if item["type"] == "agentMessage" && item["phase"] == "commentary"

    {
      "userMessage" => "You",
      "agentMessage" => "Codex",
      "reasoning" => "Reasoning",
      "plan" => "Plan",
      "commandExecution" => "Command",
      "fileChange" => "File changes",
      "mcpToolCall" => "Used tool",
      "dynamicToolCall" => "Used tool",
      "collabAgentToolCall" => "Delegated work",
      "subAgentActivity" => "Subagent",
      "webSearch" => "Searched the web",
      "imageView" => "Viewed image",
      "imageGeneration" => "Generated image",
      "sleep" => "Waiting",
      "enteredReviewMode" => "Entered review",
      "exitedReviewMode" => "Finished review"
    }.fetch(item["type"], item["type"].to_s.humanize.presence || "Event")
  end

  def codex_item_mark(item)
    {
      "userMessage" => "U",
      "agentMessage" => "C",
      "reasoning" => "·",
      "plan" => "P",
      "commandExecution" => "›_",
      "fileChange" => "Δ",
      "mcpToolCall" => "↗",
      "dynamicToolCall" => "↗",
      "collabAgentToolCall" => "⇄",
      "subAgentActivity" => "A",
      "webSearch" => "⌕",
      "imageView" => "◫",
      "imageGeneration" => "✦",
      "sleep" => "…"
    }.fetch(item["type"], "·")
  end

  def codex_item_detail(item)
    case item["type"]
    when "mcpToolCall"
      [ item["server"], item["tool"] ].compact_blank.join(" · ")
    when "dynamicToolCall"
      [ item["namespace"], item["tool"] ].compact_blank.join(" · ")
    when "collabAgentToolCall"
      item["prompt"].presence || item["tool"].to_s.humanize
    when "subAgentActivity"
      item["agentPath"].presence || item["kind"].to_s.humanize
    when "webSearch"
      item["query"]
    when "imageView"
      item["path"]
    when "imageGeneration"
      item["revisedPrompt"].presence || item["savedPath"]
    when "sleep"
      codex_duration(item["durationMs"])
    when "enteredReviewMode", "exitedReviewMode"
      item["review"]
    end
  end

  def codex_item_status(item)
    return "exit #{item["exitCode"]}" if item["type"] == "commandExecution" && item["exitCode"].present?

    item["status"].to_s.humanize.presence
  end

  def codex_diff_stats(diff)
    lines = diff.to_s.lines
    added = lines.count { |line| line.start_with?("+") && !line.start_with?("+++") }
    removed = lines.count { |line| line.start_with?("-") && !line.start_with?("---") }
    return "" if added.zero? && removed.zero?

    "+#{added} −#{removed}"
  end

  def codex_turn_time(turn)
    return "TURN" unless turn["startedAt"]

    Time.zone.at(turn["startedAt"]).strftime("%H:%M:%S")
  end

  def codex_turn_trace_meta(turn, trace_items: codex_trace_items(turn))
    parts = [ pluralize(trace_items.size, "step") ]
    parts << codex_duration(turn["durationMs"]) if turn["durationMs"].present?
    parts.join(" · ")
  end

  def codex_turn_running?(turn)
    !turn["status"].to_s.in?(%w[completed failed interrupted])
  end

  def codex_duration(duration_ms)
    return if duration_ms.blank?
    return "#{duration_ms}ms" if duration_ms.to_i < 1_000

    "#{(duration_ms.to_f / 1_000).round(1)}s"
  end

  def approval_title(approval)
    params = approval.payload.fetch("params", {})
    params["reason"].presence || params["command"].presence || "Codex needs your approval"
  end

  def approval_detail(approval)
    params = approval.payload.fetch("params", {})
    params["cwd"].presence || params["grantRoot"].presence
  end
end
