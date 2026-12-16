import Config

config :grid_media_manager, :auto_refresh_results, false

# Configure your database
#
# The MIX_TEST_PARTITION environment variable can be used
# to provide built-in test partitioning in CI environment.
# Run `mix help test` for more information.
config :grid_media_manager, GridMediaManager.Repo,
  username: "postgres",
  password: "postgres",
  hostname: "localhost",
  database: "grid_media_manager_test#{System.get_env("MIX_TEST_PARTITION")}",
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: System.schedulers_online() * 2

# We don't run a server during test. If one is required,
# you can enable the server option below.
config :grid_media_manager, GridMediaManagerWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "oMh/FBUUeCtE1FsBqObaqTt4MAbDpfB0nLace7pGYh+7JNhKVuaLA9wBcES7Q2bi",
  server: false

# In test we don't send emails
config :grid_media_manager, GridMediaManager.Mailer, adapter: Swoosh.Adapters.Test

# Disable swoosh api client as it is only required for production adapters
config :swoosh, :api_client, false

# Print only warnings and errors during test
config :logger, level: :warning

# Initialize plugs at runtime for faster test compilation
config :phoenix, :plug_init_mode, :runtime

# Enable helpful, but potentially expensive runtime checks
config :phoenix_live_view,
  enable_expensive_runtime_checks: true

config :grid_media_manager, :exploration_worker_enabled, false

config :grid_media_manager, :weekly_worker_enabled, false
