require "test_helper"

class Api::IngredientsControllerTest < ActionDispatch::IntegrationTest
  test "lists common ingredients, most used first" do
    Ingredient.create!(name: "garlic", recipes_count: 50)
    Ingredient.create!(name: "butter", recipes_count: 80)
    Ingredient.create!(name: "saffron", recipes_count: 2)

    get api_ingredients_path

    assert_response :success
    assert_equal [ "butter", "garlic" ], response.parsed_body
  end
end
