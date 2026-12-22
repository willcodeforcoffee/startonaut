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

ActiveRecord::Schema[8.1].define(version: 2026_12_21_130000) do
  create_table "action_text_rich_texts", force: :cascade do |t|
    t.string "name", null: false
    t.text "body"
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["record_type", "record_id", "name"], name: "index_action_text_rich_texts_uniqueness", unique: true
  end

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "bookmark_clicks", force: :cascade do |t|
    t.integer "bookmark_id", null: false
    t.datetime "clicked_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["bookmark_id", "clicked_at"], name: "index_bookmark_clicks_on_bookmark_id_and_clicked_at"
    t.index ["bookmark_id"], name: "index_bookmark_clicks_on_bookmark_id"
  end

  create_table "bookmarks", force: :cascade do |t|
    t.string "url", null: false
    t.string "title"
    t.text "description"
    t.integer "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "feed_url"
    t.string "feed_status", default: "ok", null: false
    t.integer "feed_failure_count", default: 0, null: false
    t.datetime "feed_checked_at"
    t.datetime "feed_last_success_at"
    t.string "feed_error_message"
    t.index ["feed_status"], name: "index_bookmarks_on_feed_status"
    t.index ["url", "user_id"], name: "index_bookmarks_on_url_and_user_id", unique: true
    t.index ["user_id"], name: "index_bookmarks_on_user_id"
  end

  create_table "bookmarks_tags", id: false, force: :cascade do |t|
    t.integer "bookmark_id", null: false
    t.integer "tag_id", null: false
    t.index ["bookmark_id"], name: "index_bookmarks_tags_on_bookmark_id"
    t.index ["tag_id", "bookmark_id"], name: "index_bookmarks_tags_on_tag_id_and_bookmark_id"
  end

  create_table "feature_flags", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.boolean "enabled", default: false, null: false
    t.string "name", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_feature_flags_on_name", unique: true
  end

  create_table "feed_articles", force: :cascade do |t|
    t.integer "bookmark_id", null: false
    t.string "title"
    t.string "url"
    t.text "description"
    t.string "guid"
    t.datetime "published_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["bookmark_id", "guid"], name: "index_feed_articles_on_bookmark_id_and_guid", unique: true
    t.index ["bookmark_id", "published_at", "id"], name: "index_feed_articles_on_bookmark_id_and_published_at_and_id"
    t.index ["bookmark_id"], name: "index_feed_articles_on_bookmark_id"
    t.index ["published_at", "id"], name: "index_feed_articles_on_published_at_and_id"
  end

  create_table "pages", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "name", null: false
    t.string "segment", null: false
    t.boolean "home", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "name"], name: "index_pages_on_user_id_and_name", unique: true
    t.index ["user_id", "segment"], name: "index_pages_on_user_id_and_segment", unique: true
    t.index ["user_id"], name: "index_pages_on_user_id_where_home", unique: true, where: "home"
  end

  create_table "sessions", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "tags", force: :cascade do |t|
    t.string "name", null: false
    t.integer "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "favorite", default: false, null: false
    t.boolean "can_delete", default: false
    t.index ["user_id"], name: "index_tags_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "admin", default: false, null: false
    t.datetime "last_signed_in_at"
    t.string "timezone", default: "UTC", null: false
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
  end

  create_table "widget_tags", force: :cascade do |t|
    t.integer "widget_id", null: false
    t.integer "tag_id", null: false
    t.string "operator", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["tag_id"], name: "index_widget_tags_on_tag_id"
    t.index ["widget_id"], name: "index_widget_tags_on_widget_id"
  end

  create_table "widgets", force: :cascade do |t|
    t.integer "page_id", null: false
    t.integer "tag_id"
    t.string "type", null: false
    t.integer "position", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "per_page"
    t.index ["page_id", "position"], name: "index_widgets_on_page_id_and_position"
    t.index ["tag_id"], name: "index_widgets_on_tag_id"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "bookmark_clicks", "bookmarks"
  add_foreign_key "bookmarks", "users"
  add_foreign_key "feed_articles", "bookmarks"
  add_foreign_key "pages", "users"
  add_foreign_key "sessions", "users"
  add_foreign_key "tags", "users"
  add_foreign_key "widget_tags", "tags", on_delete: :cascade
  add_foreign_key "widget_tags", "widgets", on_delete: :cascade
  add_foreign_key "widgets", "pages"
  add_foreign_key "widgets", "tags"
end
