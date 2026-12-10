# Turns a raw recipe line such as "2 cloves garlic, minced" into a short,
# lowercase ingredient name ("garlic") that we can match user input against.
#
# This is deliberately heuristic: the dataset is free text, and we only need a
# name that is good enough for word matching, not a perfect NLP parse. The raw
# line is always kept for display.
class Ingredient::Parser
  UNICODE_FRACTIONS = "¼½¾⅐⅑⅒⅓⅔⅕⅖⅗⅘⅙⅚⅛⅜⅝⅞".freeze

  UNITS = %w[
    cup cups tablespoon tablespoons tbsp teaspoon teaspoons tsp
    ounce ounces oz pound pounds lb lbs gram grams g kilogram kilograms kg
    milliliter milliliters ml liter liters l quart quarts pint pints gallon gallons
    fluid pinch pinches dash dashes drop drops
    package packages packet packets envelope envelopes can cans jar jars bottle bottles
    container containers box boxes bag bags carton cartons tub tubs
    clove cloves slice slices stalk stalks sprig sprigs bunch bunches head heads
    stick sticks piece pieces cube cubes leaf leaves loaf loaves fillet fillets
    sheet sheets strip strips handful handfuls square squares inch inches
    large medium small
  ].freeze

  # Comma-separated tails made only of these words are preparation notes
  # ("chopped", "or to taste", "divided") rather than part of the ingredient.
  PREP_WORDS = %w[
    and or to taste as needed for more less if desired optional divided plus
    into cut thin thinly finely coarsely roughly freshly lightly well very
    about at room temperature into pieces bite size inch chunks cubes rings
    strips halves wedges lengthwise crosswise thick at least of the a an in with
    such each other extra beaten
  ].freeze

  # Leading preparation words that don't change *what* the ingredient is.
  # "chopped fresh basil" -> "basil". Words like "ground" or "dried" are kept on
  # purpose: "ground beef" and "dried cranberries" are what a user would type.
  LEADING_PREP = %w[
    chopped minced diced sliced shredded grated crushed cubed julienned
    fresh freshly finely coarsely thinly roughly packed lightly firmly
    melted softened cooked uncooked peeled pitted seeded halved quartered
  ].freeze

  QUANTITY = /\A[\s\d#{UNICODE_FRACTIONS}\/.,-]+/
  UNIT = /\A(?:#{UNITS.join("|")})\b\.?/
  # "1 can or bottle beer", "peeled, pitted, and chopped peaches"
  CONNECTOR = /\A(?:of|and|or (?:#{UNITS.join("|")}))\b/
  PREP_PREFIX = /\A(?:#{LEADING_PREP.join("|")})\b/

  TRAILING_NOTES = /
    \s*\b(?:
      (?:or\s)?(?:to\staste|as\sneeded|if\sdesired|optional)
      | for\s(?:frying|garnish|serving|dusting|kneading|greasing|brushing|topping|decoration)
    ).*\z
  /x

  def self.call(line)
    new(line).name
  end

  def initialize(line)
    @line = line.to_s
  end

  def name
    text = @line.downcase.tr(UNICODE_FRACTIONS, " ") # before transliterating them to "?"
    text = ActiveSupport::Inflector.transliterate(text)  # "jalapeño" -> "jalapeno"
    text = text.gsub(/\([^)]*\)/, " ")              # "(12 ounce)"
    text = text.split(/\s+[-—]\s+/).first.to_s      # "chicken - cut into cubes"

    # Usually the prep notes come after the comma ("onion, chopped"), but
    # sometimes before ("peeled, pitted, and chopped peaches"): fall back to
    # the whole line when dropping the tail leaves nothing.
    clean(drop_prep_segments(text)).presence || clean(text.tr(",", " "))
  end

  private

  def clean(text)
    text = text.sub(TRAILING_NOTES, "")
    text = strip_quantities_and_units(text)
    text.gsub(/[^a-z0-9\s'&-]/, " ").squeeze(" ").strip
  end

  def drop_prep_segments(text)
    head, *tail = text.split(",")
    kept = tail.take_while { |segment| !prep_segment?(segment) }
    [ head, *kept ].join(",")
  end

  def prep_segment?(segment)
    words = segment.scan(/[a-z]+/)
    words.empty? || words.all? { |w| PREP_WORDS.include?(w) || w.end_with?("ed", "ly") }
  end

  def strip_quantities_and_units(text)
    loop do
      stripped = text
        .sub(QUANTITY, "")
        .sub(UNIT, "")
        .sub(CONNECTOR, "")
        .sub(PREP_PREFIX, "")
        .lstrip
      return stripped if stripped == text
      text = stripped
    end
  end
end
