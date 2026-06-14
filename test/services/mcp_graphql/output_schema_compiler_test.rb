require "test_helper"

class McpGraphqlOutputSchemaCompilerTest < ActiveSupport::TestCase
  setup { Catalog.reset! }

  test "the result envelope tolerates a null data payload" do
    operation = McpGraphql::Registry.default.operations.find { |candidate| candidate.name == "RenameProduct" }
    data_schema = operation.output_schema.dig(:properties, :data)

    # `data` must accept either the selected object shape or an outright null,
    # because a non-null field error nulls the whole `data` payload.
    assert_equal [ :anyOf ], data_schema.keys
    assert_includes data_schema[:anyOf], { type: "null" }
  end

  # Regression: a GraphQL field error nulls `data`, which previously failed the
  # generated output schema and surfaced an opaque "-32603 Internal error"
  # instead of the GraphQL error message, even with result validation enabled.
  test "an errored GraphQL operation passes result validation and surfaces its errors" do
    registry = McpGraphql::Registry.default
    factory = McpGraphql::ToolFactory.new(schema: registry.schema)
    server = MCP::Server.new(
      name: "test",
      version: "1.0.0",
      tools: registry.operations.map { |operation| factory.build(operation) },
      configuration: MCP::Configuration.new(validate_tool_call_results: true)
    )

    response = JSON.parse(server.handle_json(JSON.generate(
      jsonrpc: "2.0",
      id: 1,
      method: "tools/call",
      params: { name: "rename_product", arguments: { id: "missing", name: "X" } }
    )))

    assert_nil response["error"], "validated result should not raise a JSON-RPC error"
    structured = response.dig("result", "structuredContent")
    assert_nil structured.fetch("data")
    assert_equal "Product not found", structured.dig("errors", 0, "message")
  end
end
