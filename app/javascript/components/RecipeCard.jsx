import { useState } from "react"

export default function RecipeCard({ recipe }) {
  const ready = recipe.missing.length === 0

  return (
    <li className={`recipe${ready ? " recipe--ready" : ""}`}>
      <RecipeImage src={recipe.image} />

      <div className="recipe__body">
        <h2 className="recipe__title">
          {/* The dataset has no instructions: link to the recipe on the original site. */}
          <a href={recipe.url} target="_blank" rel="noopener noreferrer">{recipe.title}</a>
        </h2>

        <p className="recipe__meta">
          {recipe.rating != null && <span><span className="visually-hidden">Rated</span> ★ {recipe.rating.toFixed(1)}</span>}
          {recipe.total_time != null && <span>{formatDuration(recipe.total_time)}</span>}
          {recipe.category && <span>{recipe.category}</span>}
        </p>

        {ready ? (
          <p className="recipe__status recipe__status--ready">✓ You have everything you need</p>
        ) : (
          <p className="recipe__status">
            Missing {recipe.missing.length} of {recipe.lines.length}: {toSentence(recipe.missing)}
          </p>
        )}

        <details className="recipe__ingredients">
          <summary>All ingredients</summary>
          <ul>
            {recipe.lines.map((line, index) => (
              <li key={index} className={line.owned ? "owned" : "missing"}>
                <span aria-hidden="true">{line.owned ? "✓" : "✗"}</span>{" "}
                <span className="visually-hidden">{line.owned ? "You have:" : "Missing:"}</span>
                {line.text}
              </li>
            ))}
          </ul>
        </details>
      </div>
    </li>
  )
}

// Images come from a third-party site: hide the ones that fail to load rather
// than showing a broken image icon.
function RecipeImage({ src }) {
  const [failed, setFailed] = useState(false)
  if (!src || failed) return null

  return <img src={src} alt="" loading="lazy" className="recipe__image" onError={() => setFailed(true)} />
}

export function formatDuration(minutes) {
  const hours = Math.floor(minutes / 60)
  const rest = minutes % 60
  if (hours === 0) return `${rest} min`
  return rest ? `${hours} h ${rest} min` : `${hours} h`
}

export function toSentence(words) {
  if (words.length <= 1) return words.join("")
  return `${words.slice(0, -1).join(", ")} and ${words.at(-1)}`
}
