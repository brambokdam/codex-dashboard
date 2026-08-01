class PendingApprovalsController < ApplicationController
  before_action :set_codex_thread

  def update
    approval = @codex_thread.pending_approvals.pending.find(params[:id])
    decision = params.expect(:decision)
    unless PendingApproval::DECISIONS.include?(decision)
      head :unprocessable_content
      return
    end

    Codex.gateway.respond_to_approval(
      approval:,
      decision:
    )
    approval.resolve!(decision)
    @codex_thread.update!(status: @codex_thread.active_turn_id.present? ? :running : :idle)

    respond_to do |format|
      format.html { redirect_to @codex_thread, notice: "Approval answered." }
      format.json { head :no_content }
    end
  rescue Codex::AppServerClient::Error => error
    respond_to do |format|
      format.html { redirect_to @codex_thread, alert: error.message }
      format.json { render json: { error: error.message }, status: :bad_gateway }
    end
  end

  private

  def set_codex_thread
    @codex_thread = CodexThread.find(params[:codex_thread_id])
  end
end
