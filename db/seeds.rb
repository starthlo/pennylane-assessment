# Loads ~10,000 recipes from db/data/recipes-en.json.gz. Takes ~15 seconds.
count = Recipe::Importer.call
puts "Imported #{count} recipes"
