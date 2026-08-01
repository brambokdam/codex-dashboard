require "test_helper"

class CodexThreadTest < ActiveSupport::TestCase
  setup do
    @workspace = Workspace.create!(name: "Dashboard", path: Rails.root.join("test/fixtures/files/repository").to_s)
    @thread = @workspace.codex_threads.create!(external_id: "thread-1", title: "Test the dashboard")
  end

  test "tracks a turn from start through completion" do
    @thread.record_event!(
      "method" => "turn/started",
      "params" => { "turn" => { "id" => "turn-1" } }
    )

    assert @thread.running?
    assert_equal "turn-1", @thread.active_turn_id

    @thread.record_event!(
      "method" => "turn/completed",
      "params" => { "turn" => { "id" => "turn-1", "status" => "completed" } }
    )

    assert @thread.idle?
    assert_nil @thread.active_turn_id
  end

  test "marks approval requests as waiting" do
    @thread.record_event!(
      "method" => "item/commandExecution/requestApproval",
      "params" => {}
    )

    assert @thread.waiting_for_approval?
  end
end
