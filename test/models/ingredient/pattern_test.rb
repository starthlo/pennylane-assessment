require "test_helper"

class Ingredient::PatternTest < ActiveSupport::TestCase
  test "normalizes user input" do
    assert_equal [ "eggs", "green onions", "creme fraiche" ],
      Ingredient::Pattern.normalize_terms([ " Eggs, GREEN  onions ", "eggs", "", "Crème fraîche!" ])
  end

  test "matches whole words, singular or plural" do
    assert_matches "egg", "eggs"
    assert_matches "eggs", "egg"
    assert_matches "tomatoes", "cherry tomato"
    assert_matches "green onions", "green onion"
    assert_no_match "egg", "eggplant"
  end

  test "does not count products made from an ingredient as that ingredient" do
    assert_no_match "chicken", "chicken broth"
    assert_no_match "chicken", "cream of chicken soup"
    assert_no_match "chicken", "condensed chicken gumbo soup"
    assert_no_match "chicken", "chicken flavored rice mix"
    assert_no_match "rice", "chicken flavored rice mix"
    assert_no_match "rice", "kellogg's rice krispies cereal"
    assert_no_match "butter", "peanut butter"
    assert_no_match "olive", "olive oil"
  end

  test "only disqualifies oil, milk, flour... right after the term" do
    assert_matches "tuna", "tuna packed in oil"
  end

  test "still matches a derived product when the user asks for it" do
    assert_matches "chicken broth", "low-sodium chicken broth"
    assert_matches "peanut butter", "creamy peanut butter"
  end

  test "recognizes pantry staples" do
    [ "salt", "kosher salt", "ground black pepper", "salt and pepper", "warm water" ].each do |name|
      assert regexp_match?(Ingredient::Pattern::STAPLES, name), "#{name} should be a staple"
    end
    assert_not regexp_match?(Ingredient::Pattern::STAPLES, "red bell pepper")
  end

  test "refuses to build a pattern without terms" do
    assert_raises(ArgumentError) { Ingredient::Pattern.for([]) }
  end

  private

  def assert_matches(term, name)
    assert regexp_match?(Ingredient::Pattern.for(term), name), "#{term.inspect} should match #{name.inspect}"
  end

  def assert_no_match(term, name)
    assert_not regexp_match?(Ingredient::Pattern.for(term), name), "#{term.inspect} should not match #{name.inspect}"
  end

  # Evaluated by PostgreSQL: its regex flavor is the one used in production.
  def regexp_match?(pattern, name)
    query = Arel::SelectManager.new.project(Arel::Nodes.build_quoted(name).matches_regexp(pattern))
    Ingredient.connection.select_value(query.to_sql)
  end
end
