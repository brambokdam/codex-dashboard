require "test_helper"

class WorkspacesControllerTest < ActionDispatch::IntegrationTest
  setup do
    post session_path, params: { password: "codex" }
  end

  test "adds an existing repository to the rack" do
    assert_difference("Workspace.count") do
      post workspaces_path, params: {
        workspace: {
          name: "Codex Dashboard",
          path: Rails.root.join("test/fixtures/files/repository").to_s
        }
      }
    end

    assert_redirected_to root_path
  end

  test "renders validation errors for a missing repository" do
    assert_no_difference("Workspace.count") do
      post workspaces_path, params: {
        workspace: { name: "Missing", path: "/definitely/not/present" }
      }
    end

    assert_response :unprocessable_content
    assert_select "[role=alert]", /existing directory/
  end
end
