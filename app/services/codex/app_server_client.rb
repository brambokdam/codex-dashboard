require "json"
require "open3"
require "timeout"

module Codex
  class AppServerClient
    class Error < StandardError; end
    class TimeoutError < Error; end

    DEFAULT_TIMEOUT = 30

    def initialize(command: nil, event_handler: EventHandler.new, timeout: DEFAULT_TIMEOUT)
      @command = command || [ ENV.fetch("CODEX_BIN", "codex"), "app-server", "--listen", "stdio://" ]
      @event_handler = event_handler
      @timeout = timeout
      @startup_mutex = Mutex.new
      @write_mutex = Mutex.new
      @pending_mutex = Mutex.new
      @pending = {}
      @stderr_lines = []
      @next_id = 0
      @initialized = false
    end

    def request(method, params = {}, timeout: @timeout)
      ensure_started!
      perform_request(method, params, timeout:)
    end

    def respond(id, result)
      ensure_started!
      write_message("id" => id, "result" => result)
    end

    def running?
      @initialized && @wait_thread&.alive?
    end

    def stop
      @startup_mutex.synchronize do
        return unless @wait_thread

        @stdin&.close unless @stdin&.closed?
        Process.kill("TERM", @wait_thread.pid) if @wait_thread.alive?
        @wait_thread.join(2)
      rescue Errno::ESRCH, IOError
        nil
      ensure
        @initialized = false
        @wait_thread = nil
      end
    end

    private

    def ensure_started!
      return if running?

      @startup_mutex.synchronize do
        return if running?

        start_process
        perform_request(
          "initialize",
          {
            "clientInfo" => {
              "name" => "codex_dashboard",
              "title" => "Codex Dashboard",
              "version" => "0.1.0"
            },
            "capabilities" => {
              "experimentalApi" => true,
              "requestAttestation" => false,
              "optOutNotificationMethods" => [
                "mcpServer/startupStatus/updated",
                "thread/tokenUsage/updated",
                "thread/status/changed",
                "fs/changed",
                "rawResponseItem/completed",
                "rawResponse/completed",
                "turn/moderationMetadata",
                "model/safetyBuffering/updated"
              ]
            }
          },
          timeout: @timeout
        )
        write_message("method" => "initialized", "params" => {})
        @initialized = true
      end
    rescue StandardError
      stop
      raise
    end

    def start_process
      @stdin, @stdout, @stderr, @wait_thread = Open3.popen3(*@command)
      @reader_thread = Thread.new { read_stdout }
      @reader_thread.name = "codex-app-server-reader"
      @stderr_thread = Thread.new { read_stderr }
      @stderr_thread.name = "codex-app-server-stderr"
    rescue SystemCallError => error
      raise Error, "Could not start codex app-server: #{error.message}"
    end

    def perform_request(method, params, timeout:)
      id, queue = register_request
      write_message("method" => method, "id" => id, "params" => params)
      response = Timeout.timeout(timeout) { queue.pop }
      raise Error, response.dig("error", "message") if response["error"]

      response.fetch("result")
    rescue ::Timeout::Error
      raise TimeoutError, "codex app-server did not answer #{method} within #{timeout} seconds"
    ensure
      @pending_mutex.synchronize { @pending.delete(id) } if id
    end

    def register_request
      @pending_mutex.synchronize do
        @next_id += 1
        queue = Queue.new
        @pending[@next_id] = queue
        [ @next_id, queue ]
      end
    end

    def write_message(message)
      payload = "#{JSON.generate(message)}\n"
      @write_mutex.synchronize do
        @stdin.write(payload)
        @stdin.flush
      end
    rescue IOError, Errno::EPIPE => error
      raise Error, "Lost connection to codex app-server: #{error.message}"
    end

    def read_stdout
      @stdout.each_line do |line|
        route_message(JSON.parse(line))
      rescue JSON::ParserError => error
        Rails.logger.warn("Ignored invalid codex app-server message: #{error.message}")
      end
    ensure
      fail_pending_requests
      @initialized = false
    end

    def read_stderr
      @stderr.each_line do |line|
        text = line.chomp
        @stderr_lines = (@stderr_lines << text).last(20)
        Rails.logger.info("codex app-server: #{text}")
      end
    rescue IOError
      nil
    end

    def route_message(message)
      if message.key?("id") && !message.key?("method")
        @pending_mutex.synchronize { @pending[message["id"]]&.push(message) }
      else
        @event_handler.call(message)
      end
    rescue StandardError => error
      Rails.logger.error("Could not process codex event: #{error.class}: #{error.message}")
    end

    def fail_pending_requests
      detail = @stderr_lines.last
      message = [ "codex app-server stopped unexpectedly", detail ].compact.join(": ")
      response = { "error" => { "message" => message } }
      @pending_mutex.synchronize { @pending.each_value { |queue| queue.push(response) } }
    end
  end
end
