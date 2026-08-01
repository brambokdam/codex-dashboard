ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require "rbconfig"

module ActiveSupport
  class TestCase
    parallelize(workers: 1)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Add more helper methods to be used by all tests here...
  end
end

class FakeCodexGateway
  attr_accessor :remote_thread
  attr_reader :calls

  def initialize
    @calls = []
  end

  def start_thread(workspace:, model: nil)
    @calls << [ :start_thread, { workspace:, model: } ]
    { "id" => "remote-thread-1" }
  end

  def read_thread(external_id)
    @calls << [ :read_thread, { external_id: } ]
    remote_thread || { "id" => external_id, "turns" => [] }
  end

  def start_turn(external_id:, prompt:)
    @calls << [ :start_turn, { external_id:, prompt: } ]
    { "id" => "remote-turn-1" }
  end

  def interrupt(external_id:, turn_id:)
    @calls << [ :interrupt, { external_id:, turn_id: } ]
    {}
  end

  def respond_to_approval(approval:, decision:)
    @calls << [ :respond_to_approval, { approval:, decision: } ]
  end

  def stop
  end
end
