class CodexThreadsController < ApplicationController
  before_action :set_workspace, only: :create
  before_action :set_codex_thread, only: %i[show interrupt]

  def show
    @workspaces = Workspace.includes(:codex_threads).order(:name)
    @remote_thread = Codex.gateway.read_thread(@codex_thread.external_id)
    @pending_approvals = @codex_thread.pending_approvals.pending.order(:created_at)
    @trace_items_by_turn = trace_items_by_turn
  rescue Codex::AppServerClient::Error => error
    @workspaces ||= Workspace.includes(:codex_threads).order(:name)
    @remote_thread = { "turns" => [] }
    @pending_approvals = @codex_thread.pending_approvals.pending.order(:created_at)
    @trace_items_by_turn = trace_items_by_turn
    @connection_error = error.message
  end

  def create
    prompt = create_params[:prompt].to_s.strip
    if prompt.blank?
      redirect_to root_path, alert: "Describe the task before starting it."
      return
    end

    remote_thread = Codex.gateway.start_thread(workspace: @workspace, model: create_params[:model])
    codex_thread = @workspace.codex_threads.create!(
      external_id: remote_thread.fetch("id"),
      title: prompt.truncate(80)
    )
    turn = Codex.gateway.start_turn(external_id: codex_thread.external_id, prompt:)
    codex_thread.update!(status: :running, active_turn_id: turn["id"], last_event_at: Time.current)

    redirect_to codex_thread
  rescue Codex::AppServerClient::Error => error
    redirect_to root_path, alert: error.message
  end

  def interrupt
    if @codex_thread.active_turn_id.present?
      Codex.gateway.interrupt(
        external_id: @codex_thread.external_id,
        turn_id: @codex_thread.active_turn_id
      )
    end
    redirect_to @codex_thread, notice: "Interrupt requested."
  rescue Codex::AppServerClient::Error => error
    redirect_to @codex_thread, alert: error.message
  end

  private

  def set_workspace
    @workspace = Workspace.find(params[:workspace_id])
  end

  def set_codex_thread
    @codex_thread = CodexThread.find(params[:id])
  end

  def create_params
    params.expect(codex_thread: %i[prompt model])
  end

  def trace_items_by_turn
    @codex_thread.codex_trace_items.order(:created_at).group_by(&:turn_external_id)
  end
end
