# JSON representation of a Recipe::Search, as consumed by the React app.
class RecipeSearchSerializer
  def initialize(search)
    @search = search
  end

  def as_json(*)
    {
      query: {
        ingredients: @search.terms,
        max_time: @search.max_time,
        staples: @search.staples?,
        page: @search.page
      },
      total_count: @search.total_count,
      ready_count: @search.ready_count,
      total_pages: @search.total_pages,
      unknown_terms: @search.unknown_terms.map { |term, suggestion| { term:, suggestion: } },
      recipes: @search.results.map { |result| recipe_json(result) }
    }
  end

  private

  def recipe_json(result)
    recipe = result.recipe

    {
      id: recipe.id,
      title: recipe.title,
      url: recipe.source_search_url,
      image: recipe.image,
      rating: recipe.ratings&.to_f,
      total_time: recipe.total_time,
      category: recipe.category,
      missing: result.missing_lines.map(&:name),
      lines: result.lines.map { |line| { text: line.raw_text, owned: result.owned?(line) } }
    }
  end
end
