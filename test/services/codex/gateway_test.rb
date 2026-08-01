require "test_helper"

class Codex::GatewayTest < ActiveSupport::TestCase
  class RecordingClient
    attr_accessor :fail_first_turn
    attr_reader :requests, :responses

    def initialize
      @requests = []
      @responses = []
    end

    def request(method, params)
      @requests << [ method, params ]
      return { "thread" => { "id" => "thread-1" } } if method == "thread/start"
      return { "thread" => { "id" => "thread-1", "name" => "Proof" } } if method == "thread/read"
      return { "data" => [ { "id" => "turn-1", "items" => [] } ], "nextCursor" => nil } if method == "thread/turns/list"
      if method == "turn/start" && fail_first_turn
        self.fail_first_turn = false
        raise Codex::AppServerClient::Error, "thread not found: thread-1"
      end
      return { "turn" => { "id" => "turn-1" } } if method == "turn/start"

      {}
    end

    def respond(id, result)
      @responses << [ id, result ]
    end

    def stop
    end
  end

  setup do
    @client = RecordingClient.new
    @gateway = Codex::Gateway.new(@client)
    @workspace = Workspace.new(name: "Dashboard", path: "/srv/repos/dashboard")
  end

  test "starts a workspace-scoped thread with owner-reviewed approvals" do
    @gateway.start_thread(workspace: @workspace, model: "gpt-5.6")

    method, params = @client.requests.last
    assert_equal "thread/start", method
    assert_equal "/srv/repos/dashboard", params["cwd"]
    assert_equal "workspace-write", params["sandbox"]
    assert_equal "on-request", params["approvalPolicy"]
    assert_equal "user", params["approvalsReviewer"]
    assert_equal "gpt-5.6", params["model"]
  end

  test "reads full chronological turn history" do
    thread = @gateway.read_thread("thread-1")

    assert_equal "Proof", thread["name"]
    assert_equal [ "turn-1" ], thread["turns"].pluck("id")
    assert_equal [
      "thread/turns/list",
      {
        "threadId" => "thread-1",
        "limit" => 100,
        "sortDirection" => "asc",
        "itemsView" => "full"
      }
    ], @client.requests.last
  end

  test "sends text input and approval decisions in app-server format" do
    @gateway.start_turn(external_id: "thread-1", prompt: "Run the tests")
    approval = PendingApproval.new(
      request_method: "item/commandExecution/requestApproval",
      payload: { "id" => 42 }
    )
    @gateway.respond_to_approval(approval:, decision: "accept")

    assert_equal(
      [
        "turn/start",
        {
          "threadId" => "thread-1",
          "input" => [ { "type" => "text", "text" => "Run the tests" } ]
        }
      ],
      @client.requests.last
    )
    assert_equal [ 42, { "decision" => "accept" } ], @client.responses.last
  end

  test "resumes an existing thread when app-server has restarted" do
    @client.fail_first_turn = true

    turn = @gateway.start_turn(external_id: "thread-1", prompt: "Continue")

    assert_equal "turn-1", turn["id"]
    assert_equal %w[turn/start thread/resume turn/start], @client.requests.map(&:first)
    assert_equal({ "threadId" => "thread-1" }, @client.requests.second.last)
  end

  test "grants only the requested permissions" do
    permissions = { "network" => { "enabled" => true } }
    approval = PendingApproval.new(
      request_method: "item/permissions/requestApproval",
      payload: { "id" => "permission-1", "params" => { "permissions" => permissions } }
    )

    @gateway.respond_to_approval(approval:, decision: "accept")

    assert_equal [
      "permission-1",
      { "permissions" => permissions, "scope" => "turn" }
    ], @client.responses.last
  end
end
