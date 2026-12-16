defmodule GridMediaManagerWeb.Router do
  use GridMediaManagerWeb, :router

  pipeline :browser do
    plug GridMediaManagerWeb.Plugs.RequireStudioAccess
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {GridMediaManagerWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  pipeline :api do
    plug GridMediaManagerWeb.Plugs.RequireStudioAccess
    plug :accepts, ["json"]
    plug :fetch_session
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  scope "/experiments", GridMediaManagerWeb do
    pipe_through GridMediaManagerWeb.Plugs.RequireStudioAccess
    get "/borges/media/:file", FilmController, :media
    get "/essays/media/:file", FilmController, :media
  end

  scope "/", GridMediaManagerWeb do
    pipe_through :browser

    post "/rationalgrid/connect", RationalGridOAuthController, :connect
    get "/rationalgrid/callback", RationalGridOAuthController, :callback, log: false
    delete "/rationalgrid/disconnect", RationalGridOAuthController, :disconnect
    live "/weekly", WeeklyLive, :index
    live "/weekly/:id", WeeklyLive, :show
    live "/weekly/:id/render", WeeklyLive, :render
    live "/explorations", ExplorationLive, :index
    live "/explorations/:id", ExplorationLive, :show
    live "/", GridImportLive, :new
    live "/automation/new", AutopilotLive, :new
    live "/automation/:id", AutonomousPlannerLive, :show
    live "/automation/:id/render", BatchRenderLive, :show
    live "/media-library", MediaLibraryLive, :index
    live "/experiments/borges", FilmLabLive, :index
    live "/experiments/essays", FilmLabLive, :essays
    live "/results", PerformanceLive, :index
    live "/articles", ArticleStudioLive, :new
    live "/articles/:id", ArticleStudioLive, :show
    get "/articles/:id/download", ArticleExportController, :download
    get "/articles/:id/document", ArticleExportController, :document
    get "/media-library/assets/:id/frames/:index", PromotionAssetController, :uploaded_artifact
    get "/media-assets/:id/artifacts/:index", PromotionAssetController, :artifact
    get "/media-assets/:id/artifact.mp4", PromotionAssetController, :video_artifact

    live "/campaigns/:id/render-assets", GuidedShareStudioLive, :render_assets
    live "/campaigns/:id/studio", GuidedShareStudioLive, :show
    live "/campaigns/:id", GuidedShareStudioLive, :show
  end

  scope "/api", GridMediaManagerWeb do
    pipe_through :api

    post "/media-assets/:id/artifacts/:index", PromotionAssetController, :client_artifact
  end

  # Other scopes may use custom stacks.
  # scope "/api", GridMediaManagerWeb do
  #   pipe_through :api
  # end

  # Enable LiveDashboard and Swoosh mailbox preview in development
  if Application.compile_env(:grid_media_manager, :dev_routes) do
    # If you want to use the LiveDashboard in production, you should put
    # it behind authentication and allow only admins to access it.
    # If your application does not have an admins-only section yet,
    # you can use Plug.BasicAuth to set up some basic authentication
    # as long as you are also using SSL (which you should anyway).
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through :browser

      live_dashboard "/dashboard", metrics: GridMediaManagerWeb.Telemetry
      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end
end
