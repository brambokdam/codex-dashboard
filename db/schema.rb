# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_08_01_160100) do
  create_table "codex_threads", force: :cascade do |t|
    t.string "active_turn_id"
    t.datetime "created_at", null: false
    t.string "external_id", null: false
    t.datetime "last_event_at"
    t.string "status", default: "idle", null: false
    t.string "title", default: "New task", null: false
    t.datetime "updated_at", null: false
    t.integer "workspace_id", null: false
    t.index ["external_id"], name: "index_codex_threads_on_external_id", unique: true
    t.index ["workspace_id", "updated_at"], name: "index_codex_threads_on_workspace_id_and_updated_at"
    t.index ["workspace_id"], name: "index_codex_threads_on_workspace_id"
  end

  create_table "codex_trace_items", force: :cascade do |t|
    t.integer "codex_thread_id", null: false
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.string "external_id", null: false
    t.string "item_type", null: false
    t.json "payload", default: {}, null: false
    t.string "turn_external_id", null: false
    t.datetime "updated_at", null: false
    t.index ["codex_thread_id", "external_id"], name: "index_codex_trace_items_on_codex_thread_id_and_external_id", unique: true
    t.index ["codex_thread_id", "turn_external_id"], name: "idx_on_codex_thread_id_turn_external_id_4a2a3b6938"
    t.index ["codex_thread_id"], name: "index_codex_trace_items_on_codex_thread_id"
  end

  create_table "pending_approvals", force: :cascade do |t|
    t.integer "codex_thread_id", null: false
    t.datetime "created_at", null: false
    t.string "decision"
    t.json "payload", default: {}, null: false
    t.string "request_id", null: false
    t.string "request_method", null: false
    t.datetime "resolved_at"
    t.string "status", default: "pending", null: false
    t.datetime "updated_at", null: false
    t.index ["codex_thread_id", "status"], name: "index_pending_approvals_on_codex_thread_id_and_status"
    t.index ["codex_thread_id"], name: "index_pending_approvals_on_codex_thread_id"
    t.index ["request_id"], name: "index_pending_approvals_on_request_id", unique: true
  end

  create_table "workspaces", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.string "path", null: false
    t.datetime "updated_at", null: false
    t.index ["path"], name: "index_workspaces_on_path", unique: true
  end

  add_foreign_key "codex_threads", "workspaces"
  add_foreign_key "codex_trace_items", "codex_threads"
  add_foreign_key "pending_approvals", "codex_threads"
end
