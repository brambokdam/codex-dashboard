require "test_helper"

class PendingApprovalsControllerTest < ActionDispatch::IntegrationTest
  setup do
    post session_path, params: { password: "codex" }
    workspace = Workspace.create!(name: "Dashboard", path: Rails.root.join("test/fixtures/files/repository").to_s)
    @thread = workspace.codex_threads.create!(
      external_id: "remote-thread-1",
      title: "Approve a command",
      status: :waiting_for_approval,
      active_turn_id: "turn-1"
    )
    @approval = @thread.pending_approvals.create!(
      request_id: "42",
      request_method: "item/commandExecution/requestApproval",
      payload: { "id" => 42, "params" => { "command" => "bin/rails test" } }
    )
    @gateway = FakeCodexGateway.new
    Codex.gateway = @gateway
  end

  teardown do
    Codex.reset_gateway!
  end

  test "sends and records a valid approval decision" do
    patch codex_thread_pending_approval_path(@thread, @approval),
      params: { decision: "accept" },
      as: :json

    assert_response :no_content
    assert @approval.reload.resolved?
    assert @thread.reload.running?
    method, arguments = @gateway.calls.last
    assert_equal :respond_to_approval, method
    assert_equal @approval, arguments[:approval]
    assert_equal "accept", arguments[:decision]
  end
end
