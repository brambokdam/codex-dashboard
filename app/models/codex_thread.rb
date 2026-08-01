class CodexThread < ApplicationRecord
  belongs_to :workspace
  has_many :pending_approvals, dependent: :destroy
  has_many :codex_trace_items, dependent: :destroy

  enum :status, {
    idle: "idle",
    running: "running",
    waiting_for_approval: "waiting_for_approval",
    failed: "failed"
  }, validate: true

  validates :external_id, presence: true, uniqueness: true
  validates :title, presence: true, length: { maximum: 120 }

  scope :recent_first, -> { order(Arel.sql("COALESCE(last_event_at, created_at) DESC")) }

  def record_event!(message)
    method = message.fetch("method", "")
    attributes = { last_event_at: Time.current }

    case method
    when "turn/started"
      attributes.merge!(status: :running, active_turn_id: message.dig("params", "turn", "id"))
    when "turn/completed"
      turn = message.dig("params", "turn") || {}
      attributes.merge!(status: turn["status"] == "failed" ? :failed : :idle, active_turn_id: nil)
    when /requestApproval\z/
      attributes[:status] = :waiting_for_approval
    when "serverRequest/resolved"
      attributes[:status] = active_turn_id.present? ? :running : :idle
    end

    update!(attributes)
  end
end
