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

ActiveRecord::Schema[8.1].define(version: 2026_12_21_100620) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "notifications", force: :cascade do |t|
    t.string "recipient_id"
    t.string "recipient_contact"
    t.string "event_type"
    t.string "source_service"
    t.string "subject_type"
    t.string "subject_id"
    t.string "channel"
    t.string "title"
    t.text "body"
    t.jsonb "metadata", default: {}, null: false
    t.string "status", default: "pending", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "idempotency_key"
    t.index ["event_type"], name: "index_notifications_on_event_type"
    t.index ["idempotency_key"], name: "index_notifications_on_idempotency_key", unique: true
    t.index ["recipient_id"], name: "index_notifications_on_recipient_id"
    t.index ["subject_id"], name: "index_notifications_on_subject_id"
    t.index ["subject_type", "subject_id"], name: "index_notifications_on_subject_type_and_subject_id"
    t.index ["subject_type"], name: "index_notifications_on_subject_type"
  end
end
