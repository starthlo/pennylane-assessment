# Finds recipes the user can cook with what they have, best matches first.
#
# Ranking: each ingredient of the user's that a recipe uses offsets one
# ingredient they'd have to buy, i.e. recipes are sorted by
#
#   missing ingredients - user's ingredients used
#
# then by most user's ingredients used, fewest missing, and rating. Sorting by
# missing ingredients alone favors trivial recipes: for "chicken, rice" it
# ranked "shredded chicken" (chicken, salt, water) above every chicken-and-rice
# dish needing a single extra ingredient.
#
# Pantry staples (salt, pepper, water) count as owned unless the user opts out,
# but a recipe must use at least one ingredient the user actually listed.
class Recipe::Search
  PER_PAGE = 20
  MAX_TERMS = 20
  MAX_TIME_OPTIONS = [ 15, 30, 45, 60, 90 ].freeze

  # A recipe on the results page, with each of its lines flagged as owned or not.
  Result = Data.define(:recipe, :lines, :owned_ingredient_ids) do
    def owned?(line) = owned_ingredient_ids.include?(line.ingredient_id)
    def missing_lines = lines.reject { |line| owned?(line) }
    def ready? = missing_lines.empty?
  end

  attr_reader :terms, :max_time

  def initialize(ingredients:, max_time: nil, staples: true, page: 1)
    @terms = Ingredient::Pattern.normalize_terms(ingredients).first(MAX_TERMS)
    @max_time = max_time.to_i.presence_in(MAX_TIME_OPTIONS)
    @staples = staples
    @requested_page = page.to_i
  end

  def staples? = @staples

  def any_terms? = terms.any?

  def results
    @results ||= begin
      recipes = matched_ingredient_ids.empty? ? [] : ranked.limit(PER_PAGE).offset((page - 1) * PER_PAGE).to_a
      lines = RecipeIngredient.includes(:ingredient).where(recipe: recipes).order(:position).group_by(&:recipe_id)

      recipes.map { |recipe| Result.new(recipe:, lines: lines.fetch(recipe.id, []), owned_ingredient_ids:) }
    end
  end

  def total_count = counts.first

  # Recipes the user can cook without going shopping.
  def ready_count = counts.last

  def total_pages = [ (total_count.to_f / PER_PAGE).ceil, 1 ].max

  # Out-of-range pages (stale or hand-edited URLs) show the last page.
  def page = @requested_page.clamp(1, total_pages)

  def next_page? = page < total_pages

  # Terms that match no ingredient at all, most likely typos, with the closest
  # known ingredient when there is one: { "chiken" => "chicken" }.
  def unknown_terms
    @unknown_terms ||= ingredient_ids_by_term
      .select { |_term, ids| ids.empty? }
      .to_h { |term, _ids| [ term, Ingredient.closest_to(term) ] }
  end

  private

  # One query for all terms: every ingredient matching any term, with one
  # boolean column per term telling which term(s) it matches.
  def ingredient_ids_by_term
    @ingredient_ids_by_term ||= begin
      per_term = terms.map { |term| Ingredient.name_matches(Ingredient::Pattern.for(term)) }
      rows = any_terms? ? Ingredient.matching(Ingredient::Pattern.for(terms)).pluck(:id, *per_term) : []

      terms.each_with_index.to_h do |term, index|
        [ term, rows.select { |row| row[index + 1] }.map(&:first) ]
      end
    end
  end

  def matched_ingredient_ids = ingredient_ids_by_term.values.flatten.uniq

  def owned_ingredient_ids
    @owned_ingredient_ids ||= Set.new(matched_ingredient_ids).merge(staples? ? Ingredient.staples.ids : [])
  end

  def ranked
    stats = Arel::Table.new(:stats)
    score = Arel::Nodes::Grouping.new(Arel::Nodes::Subtraction.new(stats[:missing_count], stats[:used_count]))

    candidates.order(
      score.asc,
      stats[:used_count].desc,
      stats[:missing_count].asc,
      Recipe.arel_table[:ratings].desc.nulls_last,
      Recipe.arel_table[:id].asc
    )
  end

  # Recipes using at least one of the user's ingredients, with per recipe:
  # - used_count: how many *distinct* user ingredients it uses
  # - missing_count: how many of its lines the user doesn't have
  def candidates
    recipes = Recipe.arel_table
    stats = Arel::Table.new(:stats)
    join = recipes.join(recipe_stats.arel.as(stats.name)).on(stats[:recipe_id].eq(recipes[:id]))

    scope = Recipe.joins(join.join_sources).select(recipes[Arel.star], stats[:used_count], stats[:missing_count])
    max_time ? scope.where(total_time: ..max_time) : scope
  end

  def recipe_stats
    lines = RecipeIngredient.arel_table

    RecipeIngredient
      .where(recipe_id: RecipeIngredient.where(ingredient_id: matched_ingredient_ids).select(:recipe_id))
      .group(:recipe_id)
      .select(
        :recipe_id,
        Arel::Nodes::Count.new([ term_index(lines) ], true).as("used_count"),
        Arel.star.count.filter(lines[:ingredient_id].not_in(owned_ingredient_ids.to_a)).as("missing_count")
      )
  end

  # CASE expression giving, for a recipe line, the index of the user term it
  # matches (NULL otherwise); COUNT(DISTINCT ...) of it = user terms used.
  def term_index(lines)
    ingredient_ids_by_term.values.each_with_index.reject { |ids, _| ids.empty? }
      .reduce(Arel::Nodes::Case.new) { |node, (ids, index)| node.when(lines[:ingredient_id].in(ids)).then(index) }
  end

  def counts
    @counts ||= if matched_ingredient_ids.empty?
      [ 0, 0 ]
    else
      results_table = Arel::Table.new(:results)
      Recipe.from(candidates.arel.as(results_table.name))
        .pick(Arel.star.count, Arel.star.count.filter(results_table[:missing_count].eq(0)))
    end
  end
end
