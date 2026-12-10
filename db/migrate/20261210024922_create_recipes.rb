class CreateRecipes < ActiveRecord::Migration[7.2]
  def change
    create_table :recipes do |t|
      t.string :title, null: false
      t.integer :prep_time
      t.integer :cook_time
      # prep + cook, precomputed for the "ready in" filter; null when unknown.
      t.integer :total_time
      t.decimal :ratings, precision: 3, scale: 2
      t.string :cuisine
      t.string :category
      t.string :author
      t.text :image

      t.timestamps
    end

    add_index :recipes, :total_time
  end
end
