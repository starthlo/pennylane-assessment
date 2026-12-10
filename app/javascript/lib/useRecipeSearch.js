import { useEffect, useState } from "react"
import { fetchRecipes } from "./api"

// Fetches results whenever the query changes. Each new query aborts the
// previous request, so a slow earlier response can never overwrite a newer
// one while the user is adding ingredients.
export default function useRecipeSearch(query, attempt = 0) {
  const [state, setState] = useState({ data: null, loading: false, error: null })

  useEffect(() => {
    if (query.ingredients.length === 0) {
      setState({ data: null, loading: false, error: null })
      return
    }

    const controller = new AbortController()
    setState((previous) => ({ ...previous, loading: true, error: null }))

    fetchRecipes(query, { signal: controller.signal })
      .then((data) => setState({ data, loading: false, error: null }))
      .catch((error) => {
        if (error.name !== "AbortError") setState((previous) => ({ ...previous, loading: false, error }))
      })

    return () => controller.abort()
  }, [query, attempt])

  return state
}
