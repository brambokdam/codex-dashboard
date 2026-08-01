require "test_helper"

class CodexThreadsControllerTest < ActionDispatch::IntegrationTest
  setup do
    post session_path, params: { password: "codex" }
    @workspace = Workspace.create!(name: "Dashboard", path: Rails.root.join("test/fixtures/files/repository").to_s)
    @gateway = FakeCodexGateway.new
    Codex.gateway = @gateway
  end

  teardown do
    Codex.reset_gateway!
  end

  test "starts a local Codex thread and its first turn" do
    assert_difference("CodexThread.count") do
      post workspace_codex_threads_path(@workspace), params: {
        codex_thread: { prompt: "Add a health check", model: "" }
      }
    end

    thread = CodexThread.last
    assert_redirected_to codex_thread_path(thread)
    assert thread.running?
    assert_equal "remote-turn-1", thread.active_turn_id
    assert_equal :start_thread, @gateway.calls.first.first
    assert_equal :start_turn, @gateway.calls.second.first
  end

  test "renders the remote task proof" do
    thread = @workspace.codex_threads.create!(external_id: "remote-thread-1", title: "Inspect the proof")
    @gateway.remote_thread = {
      "id" => thread.external_id,
      "turns" => [
        {
          "id" => "turn-1",
          "status" => "completed",
          "durationMs" => 1_250,
          "items" => [
            { "id" => "user-1", "type" => "userMessage", "content" => [ { "type" => "text", "text" => "Inspect it" } ] },
            { "id" => "reasoning-1", "type" => "reasoning", "summary" => [ "Checking the project" ] },
            { "id" => "command-1", "type" => "commandExecution", "command" => "bin/rails test", "status" => "completed", "exitCode" => 0 },
            {
              "id" => "answer-1",
              "type" => "agentMessage",
              "phase" => "final_answer",
              "text" => "**Everything** passes. [View report](https://example.com/report)."
            }
          ]
        }
      ]
    }

    get codex_thread_path(thread)

    assert_response :success
    assert_select "[data-controller=codex-thread]"
    assert_select "h1", "Inspect the proof"
    assert_select ".local-signal--connected", "Codex connected"
    assert_select ".job-meta code", text: @workspace.path
    assert_select ".job-meta code", text: thread.external_id
    assert_select ".conversation-item--user", text: /Inspect it/
    assert_select ".work-trace" do
      assert_select ".work-trace__meta", text: "2 steps · 1.3s"
      assert_select ".trace-step", count: 2
      assert_select ".command-proof-row code", text: "bin/rails test"
    end
    assert_select ".conversation-item--assistant" do
      assert_select "strong", text: "Everything"
      assert_select 'a[href="https://example.com/report"]', text: "View report"
    end
    assert_select ".event-status", text: /EVENT/, count: 0
  end
end
