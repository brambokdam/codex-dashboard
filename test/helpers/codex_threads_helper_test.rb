require "test_helper"

class CodexThreadsHelperTest < ActionView::TestCase
  test "uses semantic production marks for proof items" do
    assert_equal "C", codex_item_mark("type" => "agentMessage")
    assert_equal "›_", codex_item_mark("type" => "commandExecution")
    assert_equal "Δ", codex_item_mark("type" => "fileChange")
  end

  test "summarizes added and removed diff lines" do
    diff = <<~DIFF
      --- a/app.rb
      +++ b/app.rb
      -old line
      +new line
      +second line
    DIFF

    assert_equal "+2 −1", codex_diff_stats(diff)
  end

  test "separates execution trace from the final answer" do
    turn = {
      "items" => [
        { "id" => "user", "type" => "userMessage" },
        { "id" => "commentary", "type" => "agentMessage", "phase" => "commentary" },
        { "id" => "reasoning", "type" => "reasoning" },
        { "id" => "final", "type" => "agentMessage", "phase" => "final_answer" }
      ]
    }

    assert_equal %w[user final], codex_conversation_items(turn).pluck("id")
    assert_equal %w[commentary reasoning], codex_trace_items(turn).pluck("id")
  end

  test "uses the last non-commentary message for legacy turns without phases" do
    turn = {
      "items" => [
        { "id" => "first", "type" => "agentMessage", "text" => "First" },
        { "id" => "last", "type" => "agentMessage", "text" => "Last" }
      ]
    }

    assert_equal [ "last" ], codex_final_items(turn).pluck("id")
    assert_equal [ "first" ], codex_trace_items(turn).pluck("id")
  end

  test "merges persisted trace items into summarized turn history" do
    turn = {
      "items" => [
        { "id" => "user", "type" => "userMessage" },
        { "id" => "final", "type" => "agentMessage", "phase" => "final_answer" }
      ]
    }
    persisted = [ { "id" => "command", "type" => "commandExecution", "command" => "pwd" } ]

    assert_equal [ "command" ], codex_trace_items(turn, persisted_items: persisted).pluck("id")
  end
end
