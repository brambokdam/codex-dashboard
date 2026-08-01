class PendingApproval < ApplicationRecord
  DECISIONS = %w[accept acceptForSession decline cancel].freeze

  belongs_to :codex_thread

  enum :status, { pending: "pending", resolved: "resolved" }, validate: true

  validates :request_id, presence: true, uniqueness: true
  validates :request_method, presence: true
  validates :decision, inclusion: { in: DECISIONS }, allow_nil: true

  def resolve!(decision)
    update!(status: :resolved, decision:, resolved_at: Time.current)
  end
end
