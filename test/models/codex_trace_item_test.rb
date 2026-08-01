require "test_helper"

class CodexTraceItemTest < ActiveSupport::TestCase
  test "accepts semantic trace items" do
    workspace = Workspace.create!(name: "Dashboard", path: Rails.root.join("test/fixtures/files/repository").to_s)
    thread = workspace.codex_threads.create!(external_id: "thread-1", title: "Trace work")

    item = thread.codex_trace_items.new(
      external_id: "command-1",
      turn_external_id: "turn-1",
      item_type: "commandExecution",
      payload: { "type" => "commandExecution", "command" => "bin/rails test" }
    )

    assert item.valid?
  end
end
