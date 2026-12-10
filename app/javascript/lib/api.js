import { searchFromQuery } from "./query"

async function getJSON(url, options) {
  const response = await fetch(url, { headers: { Accept: "application/json" }, ...options })
  if (!response.ok) throw new Error(`${url} answered ${response.status}`)
  return response.json()
}

export const fetchRecipes = (query, { signal } = {}) => getJSON(`/api/recipes${searchFromQuery(query)}`, { signal })

export const fetchIngredientSuggestions = () => getJSON("/api/ingredients")
