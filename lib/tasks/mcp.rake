namespace :mcp do
  manifest_path = Rails.root.join("config/mcp_tools.json")

  desc "Generate the committed MCP tool contract from GraphQL operations"
  task generate: :environment do
    manifest_path.write(McpGraphql::Manifest.new.to_json)
    puts "Wrote #{manifest_path}"
  end

  desc "Validate GraphQL operations and verify the committed MCP manifest"
  task check: :environment do
    generated = McpGraphql::Manifest.new.to_json
    abort "Missing #{manifest_path}. Run bin/rails mcp:generate." unless manifest_path.exist?
    abort "#{manifest_path} is stale. Run bin/rails mcp:generate and commit the result." unless manifest_path.read == generated

    puts "MCP operations are valid and #{manifest_path} is current."
  rescue McpGraphql::ValidationError => e
    abort "MCP operation validation failed:\n#{e.message}"
  end
end
