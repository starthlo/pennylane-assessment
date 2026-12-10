ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module RecipeHelpers
  # Creates a recipe with its ingredient lines, parsed like the importer does.
  def create_recipe(title, lines, ratings: 4.0, total_time: 30)
    Recipe.create!(title:, ratings:, total_time:).tap do |recipe|
      lines.each_with_index do |line, position|
        ingredient = Ingredient.find_or_create_by!(name: Ingredient::Parser.call(line))
        recipe.recipe_ingredients.create!(raw_text: line, position:, ingredient:)
      end
    end
  end
end

module ActiveSupport
  class TestCase
    # Not parallelized: the suite runs in about a second, and threads sharing
    # one database deadlock when the importer test rewrites whole tables.

    include RecipeHelpers
  end
end
