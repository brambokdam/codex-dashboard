class CreateCodexDashboardTables < ActiveRecord::Migration[8.1]
  def change
    create_table :workspaces do |t|
      t.string :name, null: false
      t.string :path, null: false

      t.timestamps
    end
    add_index :workspaces, :path, unique: true

    create_table :codex_threads do |t|
      t.references :workspace, null: false, foreign_key: true
      t.string :external_id, null: false
      t.string :title, null: false, default: "New task"
      t.string :status, null: false, default: "idle"
      t.string :active_turn_id
      t.datetime :last_event_at

      t.timestamps
    end
    add_index :codex_threads, :external_id, unique: true
    add_index :codex_threads, [ :workspace_id, :updated_at ]

    create_table :pending_approvals do |t|
      t.references :codex_thread, null: false, foreign_key: true
      t.string :request_id, null: false
      t.string :request_method, null: false
      t.json :payload, null: false, default: {}
      t.string :status, null: false, default: "pending"
      t.string :decision
      t.datetime :resolved_at

      t.timestamps
    end
    add_index :pending_approvals, :request_id, unique: true
    add_index :pending_approvals, [ :codex_thread_id, :status ]
  end
end
