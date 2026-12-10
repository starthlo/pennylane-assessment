import { useRef } from "react"
import { MAX_TIME_OPTIONS } from "../lib/query"
import IngredientInput from "./IngredientInput"

export default function SearchForm({ query, onChange }) {
  const input = useRef(null)

  // "Find recipes" with text still in the field adds it first.
  const handleSubmit = (event) => {
    event.preventDefault()
    input.current?.commitPending()
  }

  return (
    <form className="search" onSubmit={handleSubmit} role="search">
      <label htmlFor="ingredient-input" className="search__label">Ingredients you have</label>
      <IngredientInput ref={input} ingredients={query.ingredients} onChange={(ingredients) => onChange({ ingredients })} />
      <p className="hint">Press <kbd>Enter</kbd> or type a comma after each ingredient.</p>

      <div className="search__options">
        <label>
          <input type="checkbox" checked={query.staples} onChange={(event) => onChange({ staples: event.target.checked })} />
          I have salt, pepper &amp; water
        </label>

        <label>
          Ready in{" "}
          <select
            value={query.maxTime ?? ""}
            onChange={(event) => onChange({ maxTime: Number(event.target.value) || null })}
          >
            <option value="">any time</option>
            {MAX_TIME_OPTIONS.map((minutes) => (
              <option key={minutes} value={minutes}>{minutes} min or less</option>
            ))}
          </select>
        </label>

        <button type="submit" className="button">Find recipes</button>
      </div>
    </form>
  )
}
