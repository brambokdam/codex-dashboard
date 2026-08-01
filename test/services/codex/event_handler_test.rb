require "test_helper"
require "action_cable/test_helper"

class Codex::EventHandlerTest < ActiveSupport::TestCase
  include ActionCable::TestHelper

  setup do
    workspace = Workspace.create!(name: "Dashboard", path: Rails.root.join("test/fixtures/files/repository").to_s)
    @thread = workspace.codex_threads.create!(external_id: "thread-1", title: "Handle events")
    @handler = Codex::EventHandler.new
  end

  test "persists and broadcasts an approval request" do
    message = {
      "id" => 42,
      "method" => "item/commandExecution/requestApproval",
      "params" => {
        "threadId" => @thread.external_id,
        "command" => "bin/rails test"
      }
    }

    assert_broadcasts("codex_thread:#{@thread.id}", 1) do
      assert_difference("PendingApproval.count") { @handler.call(message) }
    end

    approval = PendingApproval.last
    assert_equal "42", approval.request_id
    assert @thread.reload.waiting_for_approval?
  end

  test "retires an approval resolved outside the controller" do
    approval = @thread.pending_approvals.create!(
      request_id: "42",
      request_method: "item/fileChange/requestApproval",
      payload: { "id" => 42 }
    )

    @handler.call(
      "method" => "serverRequest/resolved",
      "params" => { "threadId" => @thread.external_id, "requestId" => 42 }
    )

    assert approval.reload.resolved?
    assert_nil approval.decision
  end

  test "persists completed semantic trace items without storing protocol noise" do
    command = {
      "method" => "item/completed",
      "params" => {
        "threadId" => @thread.external_id,
        "turnId" => "turn-1",
        "item" => {
          "id" => "command-1",
          "type" => "commandExecution",
          "command" => "bin/rails test",
          "status" => "completed",
          "exitCode" => 0
        }
      }
    }

    assert_difference("CodexTraceItem.count") { @handler.call(command) }
    @handler.call(
      "method" => "thread/tokenUsage/updated",
      "params" => { "threadId" => @thread.external_id, "turnId" => "turn-1" }
    )

    item = CodexTraceItem.last
    assert_equal "commandExecution", item.item_type
    assert_equal "bin/rails test", item.payload["command"]
    assert item.completed_at.present?
    assert_equal 1, CodexTraceItem.count
  end

  test "broadcasts sanitized rendered markdown for completed prose items" do
    message = {
      "method" => "item/completed",
      "params" => {
        "threadId" => @thread.external_id,
        "turnId" => "turn-1",
        "item" => {
          "id" => "answer-1",
          "type" => "agentMessage",
          "phase" => "final_answer",
          "text" => "**Done** [unsafe](javascript:alert(1))"
        }
      }
    }

    broadcasts = capture_broadcasts("codex_thread:#{@thread.id}") do
      @handler.call(message)
    end

    assert_equal 1, broadcasts.size
    rendered_html = broadcasts.first.dig("message", "params", "item", "renderedHtml")
    assert_equal "<p><strong>Done</strong> <a href=\"\">unsafe</a></p>\n", rendered_html
    assert_not message.dig("params", "item").key?("renderedHtml")
  end
end
