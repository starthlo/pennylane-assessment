import { useEffect, useImperativeHandle, useState } from "react"
import { fetchIngredientSuggestions } from "../lib/api"
import { normalizeIngredients } from "../lib/query"

// Ingredients as removable chips: Enter or comma adds what's typed, Backspace
// in the empty field removes the last one, picking a suggestion adds it.
// Half-typed text never affects the results.
export default function IngredientInput({ ingredients, onChange, ref }) {
  const [text, setText] = useState("")
  const suggestions = useSuggestions()

  const add = (values) => {
    const next = normalizeIngredients([...ingredients, ...values])
    setText("")
    if (next.length !== ingredients.length) onChange(next)
  }

  const remove = (ingredient) => onChange(ingredients.filter((i) => i !== ingredient))

  useImperativeHandle(ref, () => ({ commitPending: () => text.trim() && add([text]) }))

  const handleKeyDown = (event) => {
    if (event.key === "Enter" || event.key === ",") {
      event.preventDefault()
      if (text.trim()) add([text])
    } else if (event.key === "Backspace" && text === "" && ingredients.length) {
      remove(ingredients.at(-1))
    }
  }

  // Choosing from the suggestion list fires an input event without an
  // inputType (Chrome) or with "insertReplacementText" (Firefox), unlike typing.
  const handleChange = (event) => {
    const { value } = event.target
    const picked = [undefined, "insertReplacementText"].includes(event.nativeEvent.inputType)
    if (picked && suggestions.includes(value)) add([value])
    else setText(value)
  }

  return (
    <div className="chips" onClick={(event) => event.target === event.currentTarget && event.currentTarget.querySelector("input").focus()}>
      {ingredients.map((ingredient) => (
        <span key={ingredient} className="chip">
          <span className="chip__label">{ingredient}</span>
          <button type="button" className="chip__remove" aria-label={`Remove ${ingredient}`} onClick={() => remove(ingredient)}>
            &times;
          </button>
        </span>
      ))}
      <input
        id="ingredient-input"
        className="chips__input"
        list="ingredient-suggestions"
        autoComplete="off"
        autoFocus={ingredients.length === 0}
        placeholder={ingredients.length ? "Add another ingredient…" : "e.g. chicken, rice, onion"}
        value={text}
        onChange={handleChange}
        onKeyDown={handleKeyDown}
      />
      <datalist id="ingredient-suggestions">
        {suggestions.map((name) => <option key={name} value={name} />)}
      </datalist>
    </div>
  )
}

function useSuggestions() {
  const [suggestions, setSuggestions] = useState([])

  useEffect(() => {
    fetchIngredientSuggestions().then(setSuggestions).catch(() => {}) // optional help: fail silently
  }, [])

  return suggestions
}
