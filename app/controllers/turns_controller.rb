class TurnsController < ApplicationController
  before_action :set_codex_thread

  def create
    prompt = turn_params[:prompt].to_s.strip
    if prompt.blank?
      redirect_to @codex_thread, alert: "Write a message before sending."
      return
    end

    turn = Codex.gateway.start_turn(external_id: @codex_thread.external_id, prompt:)
    @codex_thread.update!(status: :running, active_turn_id: turn["id"], last_event_at: Time.current)
    redirect_to @codex_thread
  rescue Codex::AppServerClient::Error => error
    redirect_to @codex_thread, alert: error.message
  end

  private

  def set_codex_thread
    @codex_thread = CodexThread.find(params[:codex_thread_id])
  end

  def turn_params
    params.expect(turn: [ :prompt ])
  end
end
