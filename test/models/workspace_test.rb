require "test_helper"

class WorkspaceTest < ActiveSupport::TestCase
  test "normalizes and accepts an existing absolute directory" do
    workspace = Workspace.new(name: "Dashboard", path: Rails.root.join("test/fixtures/files/repository/..").to_s)

    assert workspace.valid?
    assert_equal Rails.root.join("test/fixtures/files").to_s, workspace.path
  end

  test "rejects relative and missing directories" do
    workspace = Workspace.new(name: "Missing", path: "not/a/repository")

    assert_not workspace.valid?
    assert_includes workspace.errors[:path], "must be absolute"
    assert_includes workspace.errors[:path], "must be an existing directory"
  end
end
