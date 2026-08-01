class CreateCodexTraceItems < ActiveRecord::Migration[8.1]
  def change
    create_table :codex_trace_items do |t|
      t.references :codex_thread, null: false, foreign_key: true
      t.string :external_id, null: false
      t.string :turn_external_id, null: false
      t.string :item_type, null: false
      t.json :payload, null: false, default: {}
      t.datetime :completed_at

      t.timestamps
    end

    add_index :codex_trace_items, %i[codex_thread_id external_id], unique: true
    add_index :codex_trace_items, %i[codex_thread_id turn_external_id]
  end
end
