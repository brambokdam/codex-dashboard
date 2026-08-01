require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  test "requires the private dashboard password" do
    get root_path
    assert_redirected_to new_session_path

    post session_path, params: { password: "incorrect" }
    assert_response :unprocessable_content

    post session_path, params: { password: "codex" }
    assert_redirected_to root_path

    follow_redirect!
    assert_response :success
    assert_select "h1", /Choose a job|Add the first repository/
  end
end
