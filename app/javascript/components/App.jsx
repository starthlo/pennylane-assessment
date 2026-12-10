import { useEffect, useState } from "react"
import { hasIngredientsParam, queryFromSearch, searchFromQuery } from "../lib/query"
import { loadPantry, savePantry } from "../lib/pantry"
import useRecipeSearch from "../lib/useRecipeSearch"
import SearchForm from "./SearchForm"
import Results from "./Results"

// A shared link wins; otherwise start from the ingredients remembered last time.
function initialQuery() {
  const fromUrl = queryFromSearch(window.location.search)
  return hasIngredientsParam(window.location.search) ? fromUrl : { ...fromUrl, ingredients: loadPantry() }
}

export default function App() {
  const [query, setQuery] = useState(initialQuery)
  const [attempt, setAttempt] = useState(0)
  const { data, loading, error } = useRecipeSearch(query, attempt)

  // Back/forward buttons restore earlier searches.
  useEffect(() => {
    const onPopState = () => setQuery(queryFromSearch(window.location.search))
    window.addEventListener("popstate", onPopState)
    return () => window.removeEventListener("popstate", onPopState)
  }, [])

  // Every change made by the user becomes a history entry. Only these are
  // remembered: opening a link someone shared doesn't replace your own list.
  const updateQuery = (changes) => {
    const next = { ...query, page: 1, ...changes }
    window.history.pushState(null, "", window.location.pathname + searchFromQuery(next))
    if (changes.ingredients) savePantry(next.ingredients)
    setQuery(next)
  }

  return (
    <>
      <header className="page-header">
        <h1>What's for dinner?</h1>
        <p>Tell us what's in your kitchen, we'll find recipes you can cook with it.</p>
      </header>

      <SearchForm query={query} onChange={updateQuery} />

      <Results
        query={query}
        data={data}
        loading={loading}
        error={error}
        onChange={updateQuery}
        onRetry={() => setAttempt((n) => n + 1)}
      />
    </>
  )
}

