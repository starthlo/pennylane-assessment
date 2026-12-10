require "zlib"

# Loads the allrecipes.com dataset (see README) into the database.
# Re-running it replaces existing recipes, so it is safe to run twice.
class Recipe::Importer
  DEFAULT_PATH = Rails.root.join("db/data/recipes-en.json.gz")
  BATCH_SIZE = 1_000
  # The dataset includes dog food and pet treats. Not what anyone wants when
  # wondering what to cook for dinner.
  EXCLUDED_CATEGORIES = [ "Pet Food", "Pet Treats" ].freeze
  # Most images go through an image proxy that no longer works (HTTP 400); the
  # original URL is in its `url` parameter and is still served.
  IMAGE_PROXY_HOST = "imagesvc.meredithcorp.io"

  # A recipe from the dataset, ready to insert.
  Entry = Data.define(:attributes, :lines) do
    def ingredient_names = lines.map(&:last).uniq
  end

  def self.call(path = DEFAULT_PATH)
    new(path).call
  end

  def initialize(path)
    @path = path
  end

  # Returns the number of recipes imported.
  def call
    entries = read.reject { |data| EXCLUDED_CATEGORIES.include?(data["category"]) }.map { |data| entry_for(data) }

    Recipe.transaction do
      RecipeIngredient.delete_all
      Recipe.delete_all
      Ingredient.delete_all

      ingredient_ids = insert_ingredients(entries)
      entries.each_slice(BATCH_SIZE) { |batch| insert_recipes(batch, ingredient_ids) }
    end

    entries.size
  end

  private

  def read
    JSON.parse(Zlib::GzipReader.open(@path, encoding: "UTF-8", &:read))
  end

  # Returns a name => id map.
  def insert_ingredients(entries)
    recipes_count = entries.flat_map(&:ingredient_names).tally
    rows = recipes_count.map { |name, count| { name:, recipes_count: count } }

    Ingredient.insert_all!(rows, returning: %i[name id]).rows.to_h
  end

  def insert_recipes(entries, ingredient_ids)
    recipe_ids = Recipe.insert_all!(entries.map(&:attributes), returning: :id).rows.flatten

    rows = entries.zip(recipe_ids).flat_map do |entry, recipe_id|
      entry.lines.each_with_index.map do |(raw_text, name), position|
        { recipe_id:, ingredient_id: ingredient_ids.fetch(name), position:, raw_text: }
      end
    end
    RecipeIngredient.insert_all!(rows) if rows.any?
  end

  def entry_for(data)
    Entry.new(attributes: recipe_attributes(data), lines: ingredient_lines(data).map { |line| [ line, Ingredient::Parser.call(line) ] })
  end

  def recipe_attributes(data)
    prep, cook = data["prep_time"].to_i, data["cook_time"].to_i

    {
      title: data["title"].to_s.strip,
      prep_time: prep,
      cook_time: cook,
      total_time: (prep + cook).nonzero?, # unknown rather than "0 minutes"
      ratings: data["ratings"].presence,
      cuisine: data["cuisine"].presence,
      category: data["category"].presence,
      author: data["author"].presence,
      image: image_url(data["image"])
    }
  end

  # Unwraps proxied images and drops the site's generic placeholder: no image
  # beats a fake one.
  def image_url(url)
    return if url.blank? || url.include?("og-default")

    uri = URI.parse(url)
    original = Rack::Utils.parse_query(uri.query)["url"] if uri.host == IMAGE_PROXY_HOST
    original.presence || url
  rescue URI::InvalidURIError
    nil
  end

  # Drops blank lines and section headers such as "For Garnish:".
  def ingredient_lines(data)
    Array(data["ingredients"]).map(&:strip).reject { |line| line.empty? || line.end_with?(":") }
  end
end
