// People cook most evenings with roughly the same fridge: remember the list
// they typed so they don't have to type it again next time.
const KEY = "pantry"

export function loadPantry() {
  try {
    return JSON.parse(localStorage.getItem(KEY)) || []
  } catch {
    return []
  }
}

export function savePantry(ingredients) {
  try {
    if (ingredients.length) localStorage.setItem(KEY, JSON.stringify(ingredients))
    else localStorage.removeItem(KEY)
  } catch {
    // Storage can be unavailable (private mode, quota): remembering is a nicety.
  }
}
