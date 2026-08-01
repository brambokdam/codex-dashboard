Rails.application.routes.draw do
  resource :session, only: %i[new create destroy]

  resources :workspaces, only: %i[index new create destroy] do
    resources :codex_threads, only: :create
  end

  resources :codex_threads, only: :show do
    resources :turns, only: :create
    resources :pending_approvals, only: :update
    post :interrupt, on: :member
  end

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  root "workspaces#index"
end
