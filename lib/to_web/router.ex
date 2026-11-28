defmodule ToWeb.Router do
  use ToWeb, :router
  import ToWeb.UserAuth

  pipeline :browser do
    plug :accepts, ["html", "json"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {ToWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
    plug :fetch_current_user
  end

  pipeline :authenticated do
    plug :require_user
  end

  pipeline :integration do
    plug :require_api_token
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/", ToWeb do
    pipe_through :integration
    match :*, "/mcp", MCPController, :handle
  end

  scope "/api", ToWeb do
    pipe_through [:integration, :api]
    get "/lists", TaskController, :lists
    post "/tasks", TaskController, :create
  end

  scope "/", ToWeb do
    pipe_through :browser
    get "/", PageController, :home
    get "/pp", PageController, :privacy
    get "/auth/google", AuthController, :request
    get "/auth/google/callback", AuthController, :callback
    delete "/logout", AuthController, :logout

    live_session :household, on_mount: [{ToWeb.UserAuth, :require_user}] do
      live "/settings", SettingsLive
      live "/lists", ListLive, :index
      live "/lists/:id", ListLive, :index
      live "/lists/:id/edit", ListLive, :edit
      live "/lists/:id/tasks/new", ListLive, :new_task
      live "/lists/:id/tasks/:task_id/edit", ListLive, :edit_task
    end
  end

  scope "/api/push", ToWeb do
    pipe_through [:browser, :authenticated]
    post "/subscriptions", PushController, :create
    post "/test", PushController, :test_notification
    delete "/subscriptions", PushController, :delete
    patch "/preferences", PushController, :preferences
  end

  if Application.compile_env(:to, :dev_routes, false) do
    scope "/dev", ToWeb do
      pipe_through :browser
      get "/login/:person", AuthController, :development_login
    end
  end
end
