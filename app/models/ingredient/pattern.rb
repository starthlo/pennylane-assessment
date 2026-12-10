# Builds the PostgreSQL regular expressions used to match what the user typed
# against normalized ingredient names (see Ingredient::Parser).
#
# - whole words only: "egg" matches "eggs" and "egg whites" but not "eggplant"
# - singular/plural tolerant: "tomatoes" matches "tomato" and vice versa
# - multi-word terms are allowed: "green onion" matches "green onions"
# - products made from an ingredient are not that ingredient (see DERIVED_*)
module Ingredient::Pattern
  # Things almost every kitchen has. Users shouldn't have to type them, and a
  # recipe shouldn't be considered "missing" something because of them.
  # Anchored so "pepper" alone doesn't make every bell pepper count as owned.
  STAPLES = [
    "(?:kosher |sea |table |coarse )?salt",
    "(?:freshly |coarsely )?(?:ground |cracked )?(?:black )?pepper",
    "salt and (?:freshly )?(?:ground )?(?:black )?pepper",
    "(?:cold |warm |hot |boiling |ice |lukewarm )?water",
    "ice(?: cubes)?"
  ].join("|").then { |alternatives| "^(?:#{alternatives})$" }.freeze

  # Having chicken doesn't mean having chicken broth, a chicken flavored rice
  # mix or cream of chicken soup; butter isn't peanut butter; olives aren't
  # olive oil. Typing the product itself ("chicken broth") still matches it.
  DERIVED_BEFORE = %w[cream\ of peanut almond apple cocoa].freeze
  # Disqualify a match when they come right after the term ("olive oil"), but
  # not further away ("tuna packed in oil" is still tuna).
  DERIVED_NEXT = %w[
    oil milk flour wine vinegar salt powder paste extract syrup flakes noodles
    wrappers chips crackers dressing seasoning base
  ].freeze
  # Disqualify a match wherever they appear after the term.
  DERIVED_ANYWHERE_AFTER = %w[broth stock soup bouillon gravy sauce mix cereal flavored ramen].freeze

  module_function

  # Splits and cleans raw user input: "Eggs, crème fraîche" -> ["eggs", "creme fraiche"].
  def normalize_terms(raw)
    Array(raw)
      .flat_map { |value| value.to_s.split(",") }
      .map { |term| ActiveSupport::Inflector.transliterate(term.downcase) }
      .map { |term| term.gsub(/[^a-z\s'-]/, " ").squeeze(" ").strip }
      .compact_blank
      .uniq
  end

  # A regex matching ingredient names that contain any of the given terms.
  def for(terms)
    alternatives = Array(terms).flat_map { |term| variants(term) }.uniq
    raise ArgumentError, "no terms given" if alternatives.empty?

    "(?<!(?:#{DERIVED_BEFORE.join('|')})\\s)" \
      "\\m(?:#{alternatives.join('|')})(?:e?s)?\\M" \
      "(?!\\s(?:#{DERIVED_NEXT.join('|')})\\M)" \
      "(?!.*\\m(?:#{DERIVED_ANYWHERE_AFTER.join('|')})\\M)"
  end

  # "tomatoes" -> ["tomatoes", "tomato"]; only the last word is inflected
  # ("green onions" -> "green onion").
  def variants(term)
    *head, last = term.split(" ")
    [ last, last.singularize ].uniq.map do |word|
      [ *head, word ].map { |w| Regexp.escape(w) }.join("\\s+")
    end
  end
end
