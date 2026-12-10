module Api
  # GET /api/recipes?ingredients[]=eggs&ingredients[]=milk&max_time=30&staples=0&page=2
  class RecipesController < ApplicationController
    def index
      search = Recipe::Search.new(ingredients: ingredients_param, **search_options)

      render json: RecipeSearchSerializer.new(search)
    end

    private

    # Accepts both ingredients[]=a&ingredients[]=b and ingredients=a,b.
    def ingredients_param
      params.permit(:ingredients, ingredients: [])[:ingredients]
    end

    def search_options
      options = params.permit(:max_time, :page, :staples)
      { max_time: options[:max_time], page: options[:page], staples: options[:staples] != "0" }
    end
  end
end
