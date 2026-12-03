Fedipub::Engine.routes.draw do
  if Fedipub.configuration.enable_discovery
    scope path: '/' do
      get '/.well-known/webfinger', to: 'rails/server/web_finger#find', as: :webfinger
      get '/.well-known/host-meta', to: 'rails/server/web_finger#host_meta', as: :host_meta
      get '/.well-known/nodeinfo', to: 'rails/server/nodeinfo#index', as: :node_info
      get '/nodeinfo/2.0', to: 'rails/server/nodeinfo#show', as: :show_node_info
    end
  end

  if Fedipub.configuration.client_routes_path
    scope Fedipub.configuration.client_routes_path, module: 'rails/client', as: :client do
      resources :activities, only: [:index] do
        collection do
          get :feed, to: 'activities#feed'
        end
      end
      resources :actors, only: [:index, :show] do
        collection do
          get :lookup, to: 'actors#lookup'
        end
        resources :activities, only: [:index]
      end
      get :feed, to: 'activities#feed'
      resources :followings, only: [:new, :create, :destroy] do
        collection do
          post :follow, to: 'followings#follow'
        end

        member do
          put :accept, to: 'followings#accept'
        end
      end
    end
  end

  scope Fedipub.configuration.server_routes_path, module: 'rails/server', as: :server, defaults: { format: :activitypub } do
    post 'inbox', to: 'shared_inbox#create', as: :shared_inbox

    resources :actors, only: [:show] do
      member do
        get :followers
        get :following
        get :liked
        get :featured
        get :featured_tags
      end
      get :outbox, to: 'activities#outbox'
      post :inbox, to: 'activities#create'
      resources :activities, only: [:show]
      resources :followings, only: [:show]
    end
    resources :approval_stamps, only: [:show]
    scope :published do
      get ':publishable_type/:id', to: 'published#show', as: :published
    end
  end
end
