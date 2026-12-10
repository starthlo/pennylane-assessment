import { useEffect, useRef } from "react"
import RecipeCard from "./RecipeCard"

const EXAMPLES = [
  ["chicken", "rice", "onion"],
  ["eggs", "cheese", "tomatoes"],
  ["pasta", "garlic", "spinach"],
  ["ground beef", "potatoes", "carrots"],
]

export default function Results({ query, data, loading, error, onChange, onRetry }) {
  const top = useRef(null)
  const summary = summaryFor(query, data)

  const goToPage = (page) => {
    onChange({ page })
    top.current?.scrollIntoView({ behavior: "smooth" })
  }

  return (
    <section className="results" ref={top} aria-busy={loading}>
      {/* Results change in place: tell screen readers what changed. */}
      <p className="visually-hidden" aria-live="polite">{loading ? "" : summary}</p>

      {query.ingredients.length === 0 ? (
        <EmptyPantry onPick={(ingredients) => onChange({ ingredients })} />
      ) : error ? (
        <div className="notice" role="alert">
          Something went wrong while searching. <button type="button" className="link" onClick={onRetry}>Try again</button>
        </div>
      ) : !data ? (
        <p className="results-summary">Searching…</p>
      ) : (
        <>
          {data.unknown_terms.map(({ term, suggestion }) => (
            <p key={term} className="notice">
              No recipe uses <strong>“{term}”</strong>.{" "}
              {suggestion ? (
                <>
                  Did you mean{" "}
                  <button
                    type="button"
                    className="link"
                    onClick={() => onChange({ ingredients: query.ingredients.map((i) => (i === term ? suggestion : i)) })}
                  >
                    {suggestion}
                  </button>
                  ?
                </>
              ) : (
                "Check the spelling or try a more general word (e.g. “cheese” instead of “gruyère”)."
              )}
            </p>
          ))}

          {data.recipes.length === 0 ? (
            <section className="empty-state">
              <h2 className="results-summary">No recipes found</h2>
              {query.maxTime ? (
                <p>
                  Nothing ready in {query.maxTime} minutes or less with these ingredients.{" "}
                  <button type="button" className="link" onClick={() => onChange({ maxTime: null })}>
                    Show recipes of any duration
                  </button>
                </p>
              ) : (
                <p>Try adding more ingredients, or removing one that's very specific.</p>
              )}
            </section>
          ) : (
            <>
              <p className="results-summary">
                {data.total_count} {data.total_count === 1 ? "recipe" : "recipes"} using your ingredients
                {data.ready_count > 0 && <> · <strong>{data.ready_count} you can cook right now</strong></>}
              </p>

              <ol className="recipes">
                {data.recipes.map((recipe) => <RecipeCard key={recipe.id} recipe={recipe} />)}
              </ol>

              <Pagination page={data.query.page} totalPages={data.total_pages} onPage={goToPage} />
            </>
          )}
        </>
      )}
    </section>
  )
}

function EmptyPantry({ onPick }) {
  return (
    <section className="empty-state">
      <h2>Start with what's in your fridge</h2>
      <p>Add a few ingredients above. The recipes that need the fewest extra ingredients come first.</p>
      <p>Not sure where to start? Try one of these:</p>
      <ul className="examples">
        {EXAMPLES.map((example) => (
          <li key={example.join()}>
            <button type="button" onClick={() => onPick(example)}>{example.join(", ")}</button>
          </li>
        ))}
      </ul>
    </section>
  )
}

function Pagination({ page, totalPages, onPage }) {
  if (totalPages <= 1) return null

  return (
    <nav className="pagination" aria-label="Pages">
      {page > 1 && <button type="button" className="link" onClick={() => onPage(page - 1)}>← Previous</button>}
      <span>Page {page} of {totalPages}</span>
      {page < totalPages && <button type="button" className="link" onClick={() => onPage(page + 1)}>Next →</button>}
    </nav>
  )
}

function summaryFor(query, data) {
  if (!data || query.ingredients.length === 0) return ""
  if (data.recipes.length === 0) return "No recipes found"
  const ready = data.ready_count > 0 ? `, ${data.ready_count} you can cook right now` : ""
  return `${data.total_count} recipes using your ingredients${ready}`
}
