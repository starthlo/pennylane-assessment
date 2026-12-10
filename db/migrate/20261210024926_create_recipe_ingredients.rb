class CreateRecipeIngredients < ActiveRecord::Migration[7.2]
  def change
    # Trigram indexes let PostgreSQL use an index for the regex matching we do
    # on ingredient names, instead of scanning ~100k rows on every search.
    enable_extension "pg_trgm"

    create_table :recipe_ingredients do |t|
      t.references :recipe, null: false, foreign_key: true
      t.integer :position, null: false
      # The line as written in the recipe ("2 cloves garlic, minced"), shown to users.
      t.text :raw_text, null: false
      # Normalized name used for matching ("garlic"). See IngredientParser.
      t.string :name, null: false

      t.timestamps
    end

    add_index :recipe_ingredients, :name, using: :gin, opclass: :gin_trgm_ops
  end
end
