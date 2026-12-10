Rails.application.routes.draw do
  # The React app; it reads and writes the search in the URL query string.
  root "recipes#index"

  namespace :api do
    resources :recipes, only: :index
    resources :ingredients, only: :index
  end

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check
end
