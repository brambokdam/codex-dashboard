module Codex
  class Gateway
    def initialize(client)
      @client = client
    end

    def start_thread(workspace:, model: nil)
      params = {
        "cwd" => workspace.path,
        "sandbox" => "workspace-write",
        "approvalPolicy" => "on-request",
        "approvalsReviewer" => "user",
        "serviceName" => "codex_dashboard"
      }
      params["model"] = model if model.present?

      @client.request("thread/start", params).fetch("thread")
    end

    def read_thread(external_id)
      thread = @client.request(
        "thread/read",
        { "threadId" => external_id }
      ).fetch("thread")
      thread.merge("turns" => read_turns(external_id))
    end

    def start_turn(external_id:, prompt:)
      request_turn(external_id:, prompt:)
    rescue AppServerClient::Error => error
      raise unless error.message.include?("thread not found")

      @client.request("thread/resume", { "threadId" => external_id })
      request_turn(external_id:, prompt:)
    end

    def interrupt(external_id:, turn_id:)
      @client.request(
        "turn/interrupt",
        { "threadId" => external_id, "turnId" => turn_id }
      )
    end

    def respond_to_approval(approval:, decision:)
      result = if approval.request_method == "item/permissions/requestApproval"
        permissions = decision.start_with?("accept") ? approval.payload.dig("params", "permissions") : {}
        {
          "permissions" => permissions || {},
          "scope" => decision == "acceptForSession" ? "session" : "turn"
        }
      else
        { "decision" => decision }
      end

      @client.respond(approval.payload.fetch("id"), result)
    end

    def stop
      @client.stop
    end

    private

    def request_turn(external_id:, prompt:)
      @client.request(
        "turn/start",
        {
          "threadId" => external_id,
          "input" => [ { "type" => "text", "text" => prompt } ]
        }
      ).fetch("turn")
    end

    def read_turns(external_id)
      turns = []
      cursor = nil

      loop do
        params = {
          "threadId" => external_id,
          "limit" => 100,
          "sortDirection" => "asc",
          "itemsView" => "full"
        }
        params["cursor"] = cursor if cursor.present?
        page = @client.request("thread/turns/list", params)
        turns.concat(page.fetch("data"))
        cursor = page["nextCursor"]
        break if cursor.blank?
      end

      turns
    end
  end
end
