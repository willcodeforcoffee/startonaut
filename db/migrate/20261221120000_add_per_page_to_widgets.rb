class AddPerPageToWidgets < ActiveRecord::Migration[8.1]
  def change
    add_column :widgets, :per_page, :integer
  end
end
