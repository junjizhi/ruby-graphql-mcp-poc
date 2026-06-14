Rails.application.config.to_prepare do
  McpGraphql::Server.reset!
  McpGraphql::Registry.default.operations
end
