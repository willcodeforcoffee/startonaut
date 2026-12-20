class CreatePagesAndWidgets < ActiveRecord::Migration[8.1]
  def up
    # Some databases have an unused "pages" table that came from schema.rb without a migration.
    # Nothing ever wrote to it, but keep it under another name if it does have rows.
    if table_exists?(:pages)
      if select_value("SELECT COUNT(*) FROM pages").to_i.zero?
        drop_table :pages
      else
        rename_table :pages, :legacy_pages
      end
    end

    create_table :pages do |t|
      t.references :user, null: false, foreign_key: true, index: false
      t.string :name, null: false
      t.string :segment, null: false
      t.boolean :home, null: false, default: false

      t.timestamps
    end
    add_index :pages, [ :user_id, :name ], unique: true
    add_index :pages, [ :user_id, :segment ], unique: true
    add_index :pages, :user_id, unique: true, where: "home", name: "index_pages_on_user_id_where_home"

    create_table :widgets do |t|
      t.references :page, null: false, foreign_key: true, index: false
      t.references :tag, foreign_key: true
      t.string :type, null: false
      t.integer :position, null: false

      t.timestamps
    end
    add_index :widgets, [ :page_id, :position ]
  end

  def down
    drop_table :widgets
    drop_table :pages
    rename_table :legacy_pages, :pages if table_exists?(:legacy_pages)
  end
end
