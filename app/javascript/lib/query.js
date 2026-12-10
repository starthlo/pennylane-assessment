// The search lives in the URL (?ingredients[]=eggs&max_time=30&staples=0&page=2)
// so results can be shared and bookmarked, and the back button works.

export const MAX_TIME_OPTIONS = [15, 30, 45, 60, 90]

// Lowercased, trimmed, without blanks or duplicates.
export function normalizeIngredients(values) {
  return [...new Set(values.flatMap((value) => value.split(",")).map((v) => v.trim().toLowerCase()).filter(Boolean))]
}

export function queryFromSearch(search) {
  const params = new URLSearchParams(search)
  const maxTime = Number(params.get("max_time"))

  return {
    ingredients: normalizeIngredients([...params.getAll("ingredients[]"), ...params.getAll("ingredients")]),
    maxTime: MAX_TIME_OPTIONS.includes(maxTime) ? maxTime : null,
    staples: params.get("staples") !== "0",
    page: Math.max(Number(params.get("page")) || 1, 1),
  }
}

export function hasIngredientsParam(search) {
  const params = new URLSearchParams(search)
  return params.has("ingredients[]") || params.has("ingredients")
}

export function searchFromQuery({ ingredients, maxTime, staples, page }) {
  const params = new URLSearchParams()
  ingredients.forEach((ingredient) => params.append("ingredients[]", ingredient))
  if (maxTime) params.set("max_time", maxTime)
  if (!staples) params.set("staples", "0")
  if (page > 1) params.set("page", page)

  const search = params.toString()
  return search ? `?${search}` : ""
}
