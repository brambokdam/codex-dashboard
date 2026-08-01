class CodexThreadChannel < ApplicationCable::Channel
  def subscribed
    thread = CodexThread.find(params[:id])
    stream_from "codex_thread:#{thread.id}"
  end
end
