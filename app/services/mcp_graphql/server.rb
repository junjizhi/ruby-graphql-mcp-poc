module McpGraphql
  class Server
    class << self
      def transport
        @transport ||= build_transport
      end

      def reset!
        @transport = nil
      end

      private

      def build_transport
        registry = Registry.default
        factory = ToolFactory.new(schema: registry.schema)
        configuration = MCP::Configuration.new(
          validate_tool_call_arguments: true,
          validate_tool_call_results: true
        )
        server = MCP::Server.new(
          name: "ruby_graphql_mcp_poc",
          title: "Ruby GraphQL MCP POC",
          version: "1.0.0",
          instructions: "Use the curated product catalog tools. GraphQL operations are the source of truth.",
          tools: registry.operations.map { |operation| factory.build(operation) },
          configuration: configuration
        )

        MCP::Server::Transports::StreamableHTTPTransport.new(
          server,
          stateless: true,
          enable_json_response: true
        )
      end
    end
  end
end
