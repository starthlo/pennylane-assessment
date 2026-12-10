require "test_helper"

class Recipe::SearchTest < ActiveSupport::TestCase
  setup do
    @omelette = create_recipe("Omelette", [ "3 eggs", "1 tablespoon butter", "salt and pepper to taste" ], ratings: 4.5, total_time: 10)
    @pancakes = create_recipe("Pancakes", [ "2 eggs", "1 cup milk", "1 cup all-purpose flour", "1 pinch salt" ], ratings: 4.8, total_time: 20)
    @quiche = create_recipe("Quiche", [ "4 eggs", "1 cup milk", "1 cup cheddar cheese", "1 pie crust" ], ratings: 4.9, total_time: 60)
    @salad = create_recipe("Green Salad", [ "1 head lettuce", "2 tablespoons olive oil" ], ratings: 5.0, total_time: 5)
  end

  test "ranks recipes by missing ingredients, offset by how many of the user's they use" do
    # omelette: uses 2, misses 0 | pancakes: uses 1, misses 2 | quiche: uses 1, misses 3
    assert_equal [ @omelette, @pancakes, @quiche ], recipes_for("eggs", "butter")
  end

  test "a recipe using more of the user's ingredients can outrank one missing fewer" do
    plain = create_recipe("Plain Chicken", [ "1 chicken breast", "1 pinch salt" ], ratings: 4.9, total_time: 30)
    chicken_rice = create_recipe("Chicken and Rice", [ "1 chicken breast", "1 cup rice", "1 onion" ], ratings: 4.0, total_time: 40)

    assert_equal [ chicken_rice, plain ], recipes_for("chicken", "rice")
  end

  test "counts each user ingredient once, however many lines use it" do
    double_egg = create_recipe("Egg Salad", [ "2 eggs", "1 egg yolk", "1 cup mayonnaise" ], ratings: 4.0, total_time: 10)
    search = Recipe::Search.new(ingredients: [ "eggs" ])

    assert_equal 1, search.results.find { |r| r.recipe == double_egg }.recipe.used_count
  end

  test "only returns recipes using at least one of the user's ingredients" do
    assert_not_includes recipes_for("eggs"), @salad
  end

  test "counts salt and pepper as owned unless the user opts out" do
    assert_predicate result_for(@omelette, Recipe::Search.new(ingredients: [ "eggs", "butter" ])), :ready?

    without_staples = Recipe::Search.new(ingredients: [ "eggs", "butter" ], staples: false)
    assert_equal [ "salt and pepper to taste" ], result_for(@omelette, without_staples).missing_lines.map(&:raw_text)
  end

  test "filters by total time" do
    assert_equal [ @omelette, @pancakes ], recipes_for("eggs", max_time: 30)
  end

  test "ignores unsupported time limits" do
    assert_nil Recipe::Search.new(ingredients: [ "eggs" ], max_time: "7").max_time
  end

  test "counts results and recipes ready to cook" do
    search = Recipe::Search.new(ingredients: [ "eggs", "butter" ])

    assert_equal 3, search.total_count
    assert_equal 1, search.ready_count
  end

  test "flags which lines of a recipe the user has" do
    pancakes = result_for(@pancakes, Recipe::Search.new(ingredients: [ "eggs" ]))

    assert_equal [ "1 cup milk", "1 cup all-purpose flour" ], pancakes.missing_lines.map(&:raw_text)
  end

  test "reports unknown terms with the closest known ingredient" do
    create_recipe("Roast Chicken", [ "1 chicken" ]).ingredients.update_all(recipes_count: Ingredient::SUGGESTIONS_MIN_RECIPES)

    search = Recipe::Search.new(ingredients: [ "eggs", "chiken", "dragonfruit" ])
    assert_equal({ "chiken" => "chicken", "dragonfruit" => nil }, search.unknown_terms)
  end

  test "limits the number of terms" do
    terms = Array.new(Recipe::Search::MAX_TERMS + 5) { |i| "ingredient #{('a'.ord + i).chr}" }

    assert_equal Recipe::Search::MAX_TERMS, Recipe::Search.new(ingredients: terms).terms.size
  end

  test "paginates and keeps the page within range" do
    assert_equal 1, Recipe::Search.new(ingredients: [ "eggs" ], page: "-2").page
    assert_equal 1, Recipe::Search.new(ingredients: [ "eggs" ], page: "99").page
  end

  test "returns nothing without ingredients" do
    search = Recipe::Search.new(ingredients: [ " ", "" ])

    assert_not search.any_terms?
    assert_empty search.results
    assert_equal 0, search.total_count
  end

  private

  def recipes_for(*terms, **options)
    Recipe::Search.new(ingredients: terms, **options).results.map(&:recipe)
  end

  def result_for(recipe, search)
    search.results.find { |result| result.recipe == recipe }
  end
end
