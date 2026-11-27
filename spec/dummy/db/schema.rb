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

ActiveRecord::Schema[7.2].define(version: 2026_12_03_000000) do
  create_table "comments", force: :cascade do |t|
    t.text "content", null: false
    t.integer "user_id"
    t.integer "post_id"
    t.integer "parent_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "federated_url"
    t.integer "fedipub_actor_id"
    t.datetime "deleted_at"
    t.index ["fedipub_actor_id"], name: "index_comments_on_fedipub_actor_id"
    t.index ["parent_id"], name: "index_comments_on_parent_id"
    t.index ["post_id"], name: "index_comments_on_post_id"
    t.index ["user_id"], name: "index_comments_on_user_id"
  end

  create_table "fedipub_activities", force: :cascade do |t|
    t.string "entity_type", null: false
    t.integer "entity_id", null: false
    t.string "action", null: false
    t.integer "actor_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "uuid"
    t.string "to"
    t.string "cc"
    t.string "result"
    t.string "instrument"
    t.string "federated_url"
    t.index ["actor_id"], name: "index_fedipub_activities_on_actor_id"
    t.index ["entity_type", "entity_id"], name: "index_fedipub_activities_on_entity"
    t.index ["federated_url"], name: "index_fedipub_activities_on_federated_url"
    t.index ["uuid"], name: "index_fedipub_activities_on_uuid", unique: true
  end

  create_table "fedipub_actors", force: :cascade do |t|
    t.string "name"
    t.string "federated_url"
    t.string "username"
    t.string "server"
    t.string "inbox_url"
    t.string "outbox_url"
    t.string "followers_url"
    t.string "followings_url"
    t.string "profile_url"
    t.integer "entity_id"
    t.string "entity_type"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "uuid"
    t.text "public_key"
    t.text "private_key"
    t.json "extensions"
    t.boolean "local", default: false, null: false
    t.string "actor_type"
    t.string "shared_inbox_url"
    t.datetime "tombstoned_at"
    t.index ["entity_type", "entity_id"], name: "index_fedipub_actors_on_entity", unique: true
    t.index ["federated_url"], name: "index_fedipub_actors_on_federated_url", unique: true
    t.index ["uuid"], name: "index_fedipub_actors_on_uuid", unique: true
  end

  create_table "fedipub_approval_stamps", force: :cascade do |t|
    t.string "approval_type", null: false
    t.datetime "created_at", null: false
    t.integer "fedipub_actor_id", null: false
    t.string "interacting_object_url", null: false
    t.integer "interaction_target_id", null: false
    t.string "interaction_target_type", null: false
    t.datetime "updated_at", null: false
    t.string "uuid", null: false
    t.index ["fedipub_actor_id"], name: "index_fedipub_approval_stamps_on_fedipub_actor_id"
    t.index ["interaction_target_type", "interaction_target_id"], name: "index_fedipub_approval_stamps_on_interaction_target"
  end

  create_table "fedipub_blocks", force: :cascade do |t|
    t.integer "actor_id", null: false
    t.integer "blocked_actor_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["actor_id"], name: "index_fedipub_blocks_on_actor_id"
    t.index ["blocked_actor_id"], name: "index_fedipub_blocks_on_blocked_actor_id"
  end

  create_table "fedipub_followings", force: :cascade do |t|
    t.integer "actor_id", null: false
    t.integer "target_actor_id", null: false
    t.integer "status", default: 0
    t.string "federated_url"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "uuid"
    t.index ["actor_id", "target_actor_id"], name: "index_fedipub_followings_on_actor_id_and_target_actor_id", unique: true
    t.index ["actor_id"], name: "index_fedipub_followings_on_actor_id"
    t.index ["target_actor_id"], name: "index_fedipub_followings_on_target_actor_id"
    t.index ["uuid"], name: "index_fedipub_followings_on_uuid", unique: true
  end

  create_table "fedipub_hosts", force: :cascade do |t|
    t.string "domain", null: false
    t.string "nodeinfo_url"
    t.string "software_name"
    t.string "software_version"
    t.text "protocols", default: "[]"
    t.text "services", default: "{}"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["domain"], name: "index_fedipub_hosts_on_domain", unique: true
  end

  create_table "posts", force: :cascade do |t|
    t.string "title", null: false
    t.text "content", null: false
    t.integer "user_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "federated_url"
    t.integer "fedipub_actor_id"
    t.datetime "deleted_at"
    t.index ["fedipub_actor_id"], name: "index_posts_on_fedipub_actor_id"
    t.index ["user_id"], name: "index_posts_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  add_foreign_key "comments", "comments", column: "parent_id"
  add_foreign_key "comments", "fedipub_actors"
  add_foreign_key "comments", "posts"
  add_foreign_key "comments", "users"
  add_foreign_key "fedipub_activities", "fedipub_actors", column: "actor_id"
  add_foreign_key "fedipub_approval_stamps", "fedipub_actors"
  add_foreign_key "fedipub_blocks", "fedipub_actors", column: "actor_id"
  add_foreign_key "fedipub_blocks", "fedipub_actors", column: "blocked_actor_id"
  add_foreign_key "fedipub_followings", "fedipub_actors", column: "actor_id"
  add_foreign_key "fedipub_followings", "fedipub_actors", column: "target_actor_id"
  add_foreign_key "posts", "fedipub_actors"
  add_foreign_key "posts", "users"
end
