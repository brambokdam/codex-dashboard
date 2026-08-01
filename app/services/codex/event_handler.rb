module Codex
  class EventHandler
    APPROVAL_METHODS = %w[
      item/commandExecution/requestApproval
      item/fileChange/requestApproval
      item/permissions/requestApproval
    ].freeze

    def call(message)
      Rails.application.executor.wrap do
        thread = find_thread(message)
        return unless thread

        approval = persist_approval(thread, message)
        persist_trace_item(thread, message)
        resolve_server_request(thread, message)
        thread.record_event!(message)
        ActionCable.server.broadcast(
          stream_name(thread),
          { "message" => message_for_browser(message), "approvalId" => approval&.id }
        )
      end
    end

    private

    def find_thread(message)
      params = message.fetch("params", {})
      external_id = params["threadId"] || params.dig("thread", "id")
      return if external_id.blank?

      CodexThread.find_by(external_id:)
    end

    def persist_approval(thread, message)
      return unless message.key?("id") && APPROVAL_METHODS.include?(message["method"])

      PendingApproval.find_or_initialize_by(request_id: message["id"].to_s).tap do |approval|
        approval.assign_attributes(
          codex_thread: thread,
          request_method: message["method"],
          payload: message,
          status: :pending,
          decision: nil,
          resolved_at: nil
        )
        approval.save!
      end
    end

    def resolve_server_request(thread, message)
      return unless message["method"] == "serverRequest/resolved"

      request_id = message.dig("params", "requestId").to_s
      thread.pending_approvals.pending.find_by(request_id:)&.update!(
        status: :resolved,
        resolved_at: Time.current
      )
    end

    def persist_trace_item(thread, message)
      params = message.fetch("params", {})
      item = trace_item_payload(message, params)
      return unless item
      return unless CodexTraceItem::ITEM_TYPES.include?(item["type"])
      return if item["id"].blank? || params["turnId"].blank?

      trace_item = thread.codex_trace_items.find_or_initialize_by(external_id: item["id"])
      trace_item.assign_attributes(
        turn_external_id: params["turnId"],
        item_type: item["type"],
        payload: item
      )
      trace_item.completed_at = Time.current if message["method"] == "item/completed"
      trace_item.save!
    end

    def trace_item_payload(message, params)
      return params["item"] if message["method"].in?(%w[item/started item/completed])
      return unless message["method"] == "item/fileChange/patchUpdated"

      {
        "id" => params["itemId"],
        "type" => "fileChange",
        "status" => "inProgress",
        "changes" => params["changes"]
      }
    end

    def message_for_browser(message)
      return message unless message["method"] == "item/completed"

      item = message.dig("params", "item")
      text = markdown_text(item)
      return message if text.blank?

      message.deep_dup.tap do |browser_message|
        browser_message["params"]["item"]["renderedHtml"] = MarkdownRenderer.render(text)
      end
    end

    def markdown_text(item)
      return unless item
      return item["text"] if item["type"].in?(%w[agentMessage plan])

      Array(item["summary"]).join("\n") if item["type"] == "reasoning"
    end

    def stream_name(thread)
      "codex_thread:#{thread.id}"
    end
  end
end
