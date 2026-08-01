require "test_helper"

class Codex::AppServerClientTest < ActiveSupport::TestCase
  test "initializes the JSONL process and routes a request response" do
    command = [ RbConfig.ruby, Rails.root.join("test/fixtures/fake_codex_app_server.rb").to_s ]
    client = Codex::AppServerClient.new(command:, event_handler: ->(_message) { }, timeout: 2)

    response = client.request("thread/read", { "threadId" => "thread-17", "includeTurns" => true })

    assert_equal "thread-17", response.dig("thread", "id")
    assert client.running?
  ensure
    client&.stop
  end
end
