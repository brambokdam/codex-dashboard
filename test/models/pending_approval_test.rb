require "test_helper"

class PendingApprovalTest < ActiveSupport::TestCase
  test "records the owner's decision" do
    workspace = Workspace.create!(name: "Dashboard", path: Rails.root.join("test/fixtures/files/repository").to_s)
    thread = workspace.codex_threads.create!(external_id: "thread-1", title: "Test approvals")
    approval = thread.pending_approvals.create!(
      request_id: "request-1",
      request_method: "item/fileChange/requestApproval",
      payload: { "id" => "request-1" }
    )

    approval.resolve!("accept")

    assert approval.resolved?
    assert_equal "accept", approval.decision
    assert approval.resolved_at.present?
  end
end
