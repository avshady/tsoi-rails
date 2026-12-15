Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  root "pages#home"

  # Static pages
  get "/parents",     to: "pages#parents"
  get "/about",       to: "pages#about"
  get "/services",        to: "pages#services"
  get "/services/:slug",  to: "pages#service_detail", as: :service_detail
  get "/partner",     to: "pages#partner"
  get "/contact",     to: "pages#contact"
  get "/terms",       to: "pages#terms"
  get "/privacy",     to: "pages#privacy"
  get "/recognition", to: "pages#recognition"
  get "/summit",      to: "pages#summit"
  get "/summit/privacy-policy", to: "pages#summit_privacy", as: :summit_privacy
  get "/summit/terms-and-conditions", to: "pages#summit_terms", as: :summit_terms
  # PAID-ADS LANDING PAGE. Not linked from anywhere on the site (ads, QR codes and
  # social posts point here). Leads go to Ultra-Lead, not the Inquiry table.
  # View: app/views/pages/registration.html.erb  Assets: public/ads-landing/
  get "/registration", to: "pages#registration"
  # The 5% Showcase page is down for now
  get "/summit/recognitions", to: redirect("/summit")
  get "/thank-you",    to: "pages#thank_you"

  # Blog
  get "/blog",        to: "posts#index", as: :blog
  get "/blog/:slug",  to: "posts#show",  as: :blog_post

  post "/summit/notify",           to: "pages#summit_notify"
  post "/summit/awards/nominate",  to: "award_nominations#create", as: :summit_award_nominations

  # Summit CMS — server-side auth + database persistence
  get  "/summit/cms/data", to: "summit_cms#data"
  post "/summit/cms/auth", to: "summit_cms#auth"
  post "/summit/cms/save", to: "summit_cms#save"
  post "/contact/send",            to: "pages#contact_send"
  post "/services/:slug/inquiry",  to: "pages#service_inquiry", as: :service_inquiry

  # Schools
  resources :schools, only: [ :index, :show ] do
    member { post :claim }
  end

  # School Portal
  get  "/portal",           to: "portal#login",        as: :portal_login
  post "/portal/auth",      to: "portal#authenticate",  as: :portal_auth
  get  "/portal/dashboard", to: "portal#dashboard",     as: :portal_dashboard
  patch "/portal/update",   to: "portal#update",        as: :portal_update
  delete "/portal/logout",  to: "portal#logout",        as: :portal_logout

  # JSON API
  namespace :api do
    get  "schools",          to: "schools#index"
    get  "schools/filters",  to: "schools#filters"   # must be before schools/:id
    get  "schools/:id",      to: "schools#show", as: :school
    get  "schools/cities",   to: "schools#cities"
    # legacy paths
    get  "cities",           to: "schools#cities"
    get  "filters",          to: "schools#filters"

    # Blog publishing API (token auth, see Api::PostsController)
    resources :posts, param: :slug, only: [ :index, :show, :create, :update, :destroy ]
  end

  # Admin (simple, no auth for local dev)
  namespace :admin do
    root "dashboard#index"
    resources :schools, only: [ :index, :show, :edit, :update ] do
      member { post :generate_token }
    end
    resources :summit_speakers, only: [ :index, :new, :create, :edit, :update, :destroy ]
    # Blog images: upload to public/images/blog, returns Markdown snippets
    post "posts/images", to: "blog_images#create", as: :post_images
    # Render Body markdown to HTML for the form's Preview button (no save)
    post "posts/preview", to: "posts#preview", as: :preview_posts
    # Import a draft post from the pipeline's .md package + images
    get  "posts/import", to: "post_imports#new",    as: :import_posts
    post "posts/import", to: "post_imports#create"
    resources :posts

    # CMS
    get  "content",                     to: "content#index",                as: :content
    post "content/service/:slug/image", to: "content#update_service_image", as: :content_service_image
    post "content/service/:slug/text",  to: "content#update_service_text",  as: :content_service_text

    # Inquiries
    resources :inquiries, only: [ :index, :show, :update, :destroy ] do
      resources :calls, controller: "inquiry_calls", only: [ :create, :destroy ]
    end
    resources :award_nominations, only: [ :index, :show, :update, :destroy ] do
      post :resend_confirmation, on: :member
      get "files/:file_id", action: :file, on: :member, as: :file
    end
  end
end
