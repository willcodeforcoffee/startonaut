class CreateWidgetTags < ActiveRecord::Migration[8.1]
  def change
    create_table :widget_tags do |t|
      t.references :widget, null: false, foreign_key: { on_delete: :cascade }
      t.references :tag, null: false, foreign_key: { on_delete: :cascade }
      t.string :operator, null: false

      t.timestamps
    end
  end
end
