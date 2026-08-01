class CodexTraceItem < ApplicationRecord
  ITEM_TYPES = %w[
    reasoning
    plan
    commandExecution
    fileChange
    mcpToolCall
    dynamicToolCall
    collabAgentToolCall
    subAgentActivity
    webSearch
    imageView
    imageGeneration
    sleep
    enteredReviewMode
    exitedReviewMode
  ].freeze

  belongs_to :codex_thread

  validates :external_id, :turn_external_id, :item_type, presence: true
  validates :external_id, uniqueness: { scope: :codex_thread_id }
  validates :item_type, inclusion: { in: ITEM_TYPES }
end
