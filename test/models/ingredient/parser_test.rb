require "test_helper"

class Ingredient::ParserTest < ActiveSupport::TestCase
  {
    "1 cup all-purpose flour" => "all-purpose flour",
    "⅔ cup white sugar" => "white sugar",
    "1 ½ cups milk" => "milk",
    "3 (12 ounce) packages refrigerated biscuit dough" => "refrigerated biscuit dough",
    "2 cloves garlic, minced" => "garlic",
    "1 large onion, diced" => "onion",
    "1 egg, beaten" => "egg",
    "1 lemon, zested and juiced, divided" => "lemon",
    "1 (15 ounce) can kidney beans, rinsed and drained" => "kidney beans",
    "2 skinless, boneless chicken breast halves, thinly sliced" => "skinless boneless chicken breast halves",
    "¼ pound shrimp - peeled, deveined and minced to a paste" => "shrimp",
    "1 cup chopped fresh basil" => "basil",
    "salt and pepper to taste" => "salt and pepper",
    "½ cup brown sugar, or to taste" => "brown sugar",
    "vegetable oil for frying" => "vegetable oil",
    "1 (12 fluid ounce) can or bottle lager beer" => "lager beer",
    "2 cups peeled, pitted, and chopped peaches" => "peaches",
    "1 teaspoon xanthan gum" => "xanthan gum",
    "1 cup ground beef" => "ground beef",
    "2 jalapeño peppers, seeded and minced" => "jalapeno peppers"
  }.each do |line, expected|
    test "parses #{line.inspect}" do
      assert_equal expected, Ingredient::Parser.call(line)
    end
  end
end
