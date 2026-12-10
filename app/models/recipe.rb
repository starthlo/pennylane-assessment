class Recipe < ApplicationRecord
  has_many :recipe_ingredients, -> { order(:position) }, dependent: :delete_all
  has_many :ingredients, through: :recipe_ingredients

  validates :title, presence: true

  # The dataset has no instructions or source URL, so we point users to a
  # search on the original site to actually cook it.
  def source_search_url
    "https://www.allrecipes.com/search?q=#{ERB::Util.url_encode(title)}"
  end
end
