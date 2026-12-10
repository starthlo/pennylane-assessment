# ~96k ingredient lines share only ~9k distinct names. Matching the user's
# regex against the distinct names, then joining on integer ids, is several
# times faster than running the regex on every line. It also gives us a
# natural place to count how common each ingredient is (for suggestions).
class ExtractIngredients < ActiveRecord::Migration[7.2]
  def up
    create_table :ingredients do |t|
      t.string :name, null: false
      t.integer :recipes_count, null: false, default: 0

      t.timestamps
    end
    add_index :ingredients, :name, unique: true
    add_index :ingredients, :name, using: :gin, opclass: :gin_trgm_ops, name: "index_ingredients_on_name_trigram"

    add_reference :recipe_ingredients, :ingredient, foreign_key: true

    execute <<~SQL
      INSERT INTO ingredients (name, recipes_count, created_at, updated_at)
      SELECT name, COUNT(DISTINCT recipe_id), NOW(), NOW()
      FROM recipe_ingredients
      GROUP BY name;

      UPDATE recipe_ingredients
      SET ingredient_id = ingredients.id
      FROM ingredients
      WHERE ingredients.name = recipe_ingredients.name;
    SQL

    change_column_null :recipe_ingredients, :ingredient_id, false
    remove_column :recipe_ingredients, :name
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
