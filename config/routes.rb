Rails.application.routes.draw do
  get "export_bookmarks/index"
  get "export_bookmarks/show"
  resources :account, only: [ :index ]
  patch "account", to: "account#update", as: nil
  namespace :settings do
    resources :pages, except: [ :show ] do
      resources :widgets, only: [ :create, :update, :destroy ] do
        patch :move, on: :member
      end
    end
  end
  resources :tags do
    collection do
      get :search
    end
  end
  resources :bookmarks do
    resources :favicon, only: [ :index ], controller: "bookmarks_favicon_proxy"
    resources :feed_articles, only: [ :index ], controller: "bookmarks_feed_articles"
    resources :clicks, only: [ :create ], controller: "bookmark_clicks"
    member do
      post :retry_feed
    end
    collection do
      get :fetch_remote_bookmark
      post :search
    end
  end
  resources :feed_articles, only: [ :index ]
  resources :widgets, only: [] do
    resources :feed_articles, only: [ :index ], controller: "widget_feed_articles"
  end

  namespace :admin do
    resources :users, only: [ :index ]
    resource :feature_flags, only: [ :show, :update ]
    root "users#index"
  end

  # Bookmark import routes
  resources :import_bookmarks, only: [ :new, :create ]
  resources :pages, only: [ :index, :show ], param: :segment do
    collection do
      post :search
    end
  end
  resource :session
  resources :passwords, param: :token

  # User registration routes
  resources :registrations, only: [ :new, :create ]
  get "registration/success", to: "registrations#success", as: :registration_success

  get "home/index"
  get "theme", to: "home#theme", as: :theme if Rails.env.development?
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # Make changes in the HomeController redirect for authentication situations
  root "home#index"
end
