module Api
  # GET /api/ingredients: names worth suggesting while the user types.
  class IngredientsController < ApplicationController
    def index
      expires_in 1.hour, public: true

      render json: Ingredient.suggestions
    end
  end
end
