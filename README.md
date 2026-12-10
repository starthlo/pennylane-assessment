# What's for dinner?

Find recipes you can cook **tonight** with the ingredients you already have.

> The original assignment brief is in [docs/assignment.md](docs/assignment.md).

You list what's in your kitchen, and the app ranks ~10,000 recipes by **how few ingredients you are missing**. Each recipe shows what you'd still need, so you can decide in a glance between "cook it now", "skip it" and "worth a quick trip to the shop".

## User stories

**1. Find what I can cook with what I have**
> As a home cook staring into my fridge, I want to type the ingredients I have and see the recipes that need the fewest extra ingredients first, so I can decide quickly what to make tonight.

- Ingredients are entered as removable chips with suggestions taken from the dataset; results refresh as soon as the list changes.
- Results are ranked by how little I'd need to buy, balanced with how many of my ingredients they use (see below).
- The summary tells me how many recipes I can cook right now, without buying anything.

**2. Know exactly what's missing**
> As a home cook, I want to see for each recipe which ingredients I don't have, so I can judge whether a substitution or a quick shop is worth it.

- Each card lists the missing ingredients up front; the full ingredient list (expandable) marks every line ✓ or ✗.
- If something I typed matches no recipe at all, I'm told instead of it being silently ignored, with a correction when it looks like a typo ("chiken" → "Did you mean chicken?").

**3. Fit a weeknight**
> As someone cooking after work, I want to limit results to recipes that are ready in a given time, and not have to type basics like salt, pepper and water, so the results fit my evening with minimal effort.

- "Ready in" filter (15 to 90 minutes), based on prep + cook time.
- Salt, pepper and water are assumed to be in the kitchen by default (one checkbox to turn it off).
- My ingredient list is remembered for the next visit: most evenings the fridge hasn't changed much.

## Product decisions

| Decision | Why |
| --- | --- |
| Rank by `missing ingredients − my ingredients used` | The question at dinner time is "can I cook this?", so missing ingredients matter most. But ranking on that alone favors trivial recipes: for "chicken, rice", none of the top 12 used both. Each of my ingredients a recipe uses now offsets one I'd have to buy; ties go to the recipe using more of mine, then to the better rated. |
| Products made *from* an ingredient don't count as that ingredient | Having chicken doesn't mean having chicken broth or cream of chicken soup; butter isn't peanut butter. Typing "chicken broth" still matches it. |
| Pantry staples are on by default | Otherwise almost every recipe is "missing" salt, which makes the ranking useless. Only salt, pepper and water: oil or sugar are common, but not universal. |
| One page, search kept in the URL | Shareable and bookmarkable searches, browser back button works, nothing to learn. |
| Pet food recipes removed | The dataset contains dog food and pet treats; "chicken, rice" returned dog food as its 2nd result. |
| Recipe titles link to a search on allrecipes.com | The dataset has no cooking instructions or source URL. Linking out is more honest than pretending to have the recipe. |
| Kept out of scope | Accounts, favourites, quantities and unit conversion, dietary filters, shopping lists. Useful, but not needed to answer "what can I cook with what I have?". |

## How it works

### Code structure

| Where | What |
| --- | --- |
| `app/models/recipe.rb`, `ingredient.rb`, `recipe_ingredient.rb` | ActiveRecord models |
| `app/models/ingredient/parser.rb`, `pattern.rb` | Ingredient line parsing and matching rules |
| `app/models/recipe/search.rb` | Search and ranking, `Result` value object |
| `app/models/recipe/importer.rb` | Dataset import (`db:seed`) |
| `app/controllers/api/` | JSON API: `GET /api/recipes`, `GET /api/ingredients` |
| `app/serializers/recipe_search_serializer.rb` | The API's response format |
| `app/controllers/recipes_controller.rb` | Serves the page hosting the React app |
| `app/javascript/components/` | React components: search form, ingredient chips, results, recipe card |
| `app/javascript/lib/` | API client, URL ↔ search state, remembered ingredients, `useRecipeSearch` hook |

### Data model

```
recipes ──< recipe_ingredients >── ingredients
            (raw_text, position)    (name, recipes_count)
```

- `recipe_ingredients.raw_text` keeps the line as written ("2 cloves garlic, minced") for display.
- `ingredients.name` is a normalized name ("garlic") shared by all recipes. ~96k lines collapse into ~8.8k distinct names.
- `recipes.total_time` is precomputed (prep + cook, `NULL` when the dataset has none) for the time filter.

### Parsing ingredient lines — [`Ingredient::Parser`](app/models/ingredient/parser.rb)

The dataset is free text. A heuristic parser strips quantities (including `½`-style fractions), units, parentheticals ("(15 ounce)"), preparation notes ("chopped", ", divided", "or to taste") and leading adjectives ("chopped fresh basil" → "basil"), and transliterates accents ("jalapeño" → "jalapeno"). It doesn't need to be perfect: its output is only used for word matching, and users always see the original line.

### Matching — [`Ingredient::Pattern`](app/models/ingredient/pattern.rb)

Each term the user enters becomes a PostgreSQL regular expression:

- whole words only: "egg" matches "eggs" and "egg whites", not "eggplant";
- singular and plural: "tomatoes" matches "cherry tomato";
- derived products excluded with look-arounds: "chicken" doesn't match "chicken broth" or "chicken flavored rice mix", "olive" doesn't match "olive oil".

Unknown terms get a spelling suggestion from the trigram index (`similarity()`), restricted to common ingredients.

### Ranking — [`Recipe::Search`](app/models/recipe/search.rb)

1. One query matches all terms against the ~8.8k distinct ingredient names (trigram GIN index), returning which term each ingredient matches. Staples are fetched the same way.
2. One query then groups candidate recipes' lines by recipe: `used` = distinct user terms the recipe uses (`COUNT(DISTINCT CASE …)`), `missing` = lines not owned (`COUNT(*) FILTER (…)`), and orders by `missing − used`, then `used DESC`, `missing ASC`, rating.
3. A third query loads the ingredient lines of the 20 recipes on the page.

Everything is written with ActiveRecord and Arel, without SQL strings. Each recipe on the page is a `Recipe::Search::Result` value object (lines, owned or missing), which `RecipeSearchSerializer` turns into JSON.

Typical searches take ~100–200 ms in development. Matching distinct names instead of every line made searches ~3× faster (see the `ExtractIngredients` migration).

### Front end

A React app ([`app/javascript`](app/javascript)), bundled with esbuild through `jsbundling-rails`, talks to the JSON API:

- the search (ingredients, time limit, staples, page) lives in the URL, so results can be shared and bookmarked and the back button works;
- results refresh as soon as the ingredients change; each new search aborts the previous request, so a slow earlier response can't overwrite a newer one;
- ingredients are chips: Enter or comma adds what's typed, Backspace or × removes one, picking a suggestion adds it; half-typed text never affects the results;
- the ingredient list is remembered in `localStorage`, only from the user's own edits: opening a link someone shared doesn't replace it;
- the results summary is announced to screen readers through a live region, and owned/missing marks have text alternatives.

## Known limitations and next steps

- **Matching is heuristic.** "butter" still matches "butter flavored shortening", "onion" matches "french-fried onions". A curated synonym/category table (e.g. "scallion" = "green onion", "cheddar" is a "cheese") would be the next step, ideally built from search logs: what people type and don't find.
- **Quantities are ignored.** Having one egg counts as having eggs for a recipe that needs six.
- **No instructions** in the dataset, so we link out to the original site.
- **"Missing" is counted per line.** Optional garnishes and alternatives ("margarine or butter") count as missing, which overstates what you'd need to buy.
- **The time filter hides recipes without a known duration** (~300 of them).
- **Spelling suggestions** use trigram similarity, which misses transpositions in very short words ("onoin").
- **Rails 7.2 is end-of-life.** Upgrading to Rails 8.1 is the first follow-up (the Brakeman warning is acknowledged in `config/brakeman.ignore`).
- **The page needs JavaScript.** It is a client-rendered React app; server-side rendering would be the fix if that mattered.
- **Images** come from allrecipes.com and are full-size; a resizing proxy or thumbnails would make the page much lighter.
- With much more data, I'd precompute a `recipe × ingredient` matrix or move to a search engine; at 10k recipes PostgreSQL is more than enough.

## Running locally

Requirements: Ruby 3.3, Node.js 20+, PostgreSQL 14+ (the `pg_trgm` extension ships with PostgreSQL).

```sh
bundle install
npm install
bin/rails db:setup   # creates the database and imports the recipes (~15 s)
bin/dev              # Rails server + esbuild in watch mode, http://localhost:3000
```

Use the standard `PGHOST` / `PGUSER` / `PGPASSWORD` environment variables if your PostgreSQL needs credentials. The dataset is committed gzipped in [`db/data`](db/data); re-import it any time with `bin/rails db:seed`.

### Tests

```sh
bin/rails test         # parser, matching, ranking, importer and API tests
bin/rails test:system  # the React UI in a real browser (headless Chrome;
                       # SYSTEM_TEST_BROWSER=edge to use Edge)
bin/rubocop
bin/brakeman
```

## AI tools used

I used **Claude Code (Anthropic)** as an AI-assisted development tool throughout the project, particularly for:

- Generating implementation suggestions and test cases for ingredient parsing, matching, recipe ranking, and edge cases.
- Reviewing code for potential bugs, performance bottlenecks, and unnecessary complexity.
- Exploring alternative approaches to ActiveRecord queries and PostgreSQL optimizations.
- Supporting debugging, refactoring, and documentation improvements.

I directed the architectural and product decisions, evaluated implementation approaches, and refined the generated code against the project requirements.

I validated the solution through automated tests, browser-based testing, and real-world searches against the provided recipe dataset. I also reviewed query performance, accessibility, and code quality using RuboCop and Brakeman.
