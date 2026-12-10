class Ingredient < ApplicationRecord
  SUGGESTIONS_MIN_RECIPES = 10
  # pg_trgm similarity above which a name is offered as a spelling correction.
  SPELLING_SIMILARITY = 0.4

  has_many :recipe_ingredients, dependent: :restrict_with_exception

  validates :name, uniqueness: true

  scope :matching, ->(pattern) { where(name_matches(pattern)) }
  scope :staples, -> { matching(Ingredient::Pattern::STAPLES) }
  scope :common, -> { where(recipes_count: SUGGESTIONS_MIN_RECIPES..) }

  def self.name_matches(pattern)
    arel_table[:name].matches_regexp(pattern)
  end

  # Ingredient names common enough to be worth suggesting while typing.
  def self.suggestions
    Rails.cache.fetch([ "ingredient-suggestions", maximum(:updated_at) ]) do
      common.where.not(name: "").order(recipes_count: :desc).pluck(:name)
    end
  end

  # The common ingredient name closest to a (probably misspelled) term:
  # "chiken" -> "chicken". Uses the pg_trgm index on name.
  def self.closest_to(term)
    similarity = Arel::Nodes::NamedFunction.new("similarity", [ arel_table[:name], Arel::Nodes.build_quoted(term) ])

    common.where(similarity.gt(SPELLING_SIMILARITY)).order(similarity.desc, recipes_count: :desc).pick(:name)
  end
end
