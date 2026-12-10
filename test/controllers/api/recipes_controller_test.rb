require "test_helper"

class Api::RecipesControllerTest < ActionDispatch::IntegrationTest
  setup do
    create_recipe("Omelette", [ "3 eggs", "1 tablespoon butter", "salt to taste" ], ratings: 4.5, total_time: 10)
  end

  test "returns matching recipes with what is missing" do
    get api_recipes_path, params: { ingredients: [ "eggs" ] }

    assert_response :success
    recipe = json.fetch("recipes").sole
    assert_equal "Omelette", recipe["title"]
    assert_equal [ "butter" ], recipe["missing"]
    assert_equal [ true, false, true ], recipe["lines"].pluck("owned")
    assert_equal({ "total_count" => 1, "ready_count" => 0, "total_pages" => 1 }, json.slice("total_count", "ready_count", "total_pages"))
  end

  test "echoes the normalized query" do
    get api_recipes_path, params: { ingredients: [ " Eggs", "eggs" ], max_time: "30", staples: "0", page: "9" }

    assert_equal({ "ingredients" => [ "eggs" ], "max_time" => 30, "staples" => false, "page" => 1 }, json["query"])
  end

  test "accepts comma-separated ingredients" do
    get api_recipes_path, params: { ingredients: "eggs, butter" }

    assert_equal [], json["recipes"].sole["missing"]
  end

  test "suggests a spelling for ingredients no recipe uses" do
    create_recipe("Roast Chicken", [ "1 chicken" ]).ingredients.update_all(recipes_count: Ingredient::SUGGESTIONS_MIN_RECIPES)

    get api_recipes_path, params: { ingredients: [ "eggs", "chiken" ] }

    assert_equal [ { "term" => "chiken", "suggestion" => "chicken" } ], json["unknown_terms"]
  end

  test "returns nothing without ingredients" do
    get api_recipes_path

    assert_response :success
    assert_equal [], json["recipes"]
    assert_equal 0, json["total_count"]
  end

  test "ignores malformed parameters" do
    get api_recipes_path, params: { ingredients: { "a" => "eggs" }, page: "abc", max_time: "abc" }

    assert_response :success
    assert_equal [], json["recipes"]
  end

  private

  def json = response.parsed_body
end
