require "test_helper"

class Recipe::ImporterTest < ActiveSupport::TestCase
  setup do
    @path = Rails.root.join("tmp/recipes-test.json.gz")
    data = [
      {
        "title" => "Golden Sweet Cornbread", "prep_time" => 10, "cook_time" => 25, "ratings" => 4.74,
        "cuisine" => "", "category" => "Cornbread", "author" => "bluegirl",
        "image" => "https://imagesvc.meredithcorp.io/v3/mm/image?url=https%3A%2F%2Fstatic.onecms.io%2Fcornbread.jpg",
        "ingredients" => [ "1 cup all-purpose flour", "For Garnish:", "1 egg", "2 eggs, beaten" ]
      },
      {
        "title" => "Lemonade", "prep_time" => 0, "cook_time" => 0, "ratings" => 4.2,
        "image" => "https://www.allrecipes.com/img/misc/og-default.png",
        "ingredients" => [ "2 lemons", "1 cup white sugar" ]
      },
      {
        "title" => "Peanut Butter Dog Biscuits", "category" => "Pet Treats",
        "ingredients" => [ "1 cup peanut butter", "2 cups whole wheat flour" ]
      }
    ]
    Zlib::GzipWriter.open(@path) { |gz| gz.write(data.to_json) }
  end

  teardown { File.delete(@path) if File.exist?(@path) }

  test "imports recipes with their ingredient lines" do
    assert_equal 2, Recipe::Importer.call(@path)

    cornbread = Recipe.find_by!(title: "Golden Sweet Cornbread")
    assert_equal 35, cornbread.total_time
    assert_nil cornbread.cuisine
    assert_equal [ "1 cup all-purpose flour", "1 egg", "2 eggs, beaten" ], cornbread.recipe_ingredients.map(&:raw_text)
    assert_equal %w[all-purpose\ flour egg eggs], cornbread.recipe_ingredients.map(&:name)
  end

  test "skips recipes that are not for people" do
    Recipe::Importer.call(@path)

    assert_not Recipe.exists?(title: "Peanut Butter Dog Biscuits")
  end

  test "shares ingredients between recipes and counts them" do
    Recipe::Importer.call(@path)

    assert_equal 1, Ingredient.find_by!(name: "white sugar").recipes_count
    assert_equal 1, Ingredient.find_by!(name: "egg").recipes_count
  end

  test "unwraps proxied image urls and drops placeholders" do
    Recipe::Importer.call(@path)

    assert_equal "https://static.onecms.io/cornbread.jpg", Recipe.find_by!(title: "Golden Sweet Cornbread").image
    assert_nil Recipe.find_by!(title: "Lemonade").image
  end

  test "leaves total time unknown when the dataset has none" do
    Recipe::Importer.call(@path)

    assert_nil Recipe.find_by!(title: "Lemonade").total_time
  end

  test "can be run again without duplicating data" do
    2.times { Recipe::Importer.call(@path) }

    assert_equal 2, Recipe.count
  end
end
