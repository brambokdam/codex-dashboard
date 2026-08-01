require "json"

$stdout.sync = true

while (line = $stdin.gets)
  message = JSON.parse(line)
  next unless message["id"]

  result = case message["method"]
  when "initialize"
    { "userAgent" => "fake-codex/1.0" }
  when "thread/read"
    { "thread" => { "id" => message.dig("params", "threadId"), "turns" => [] } }
  else
    { "echo" => message["params"] }
  end

  puts JSON.generate("id" => message["id"], "result" => result)
end
