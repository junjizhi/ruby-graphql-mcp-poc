require "test_helper"

class McpEndpointTest < ActionDispatch::IntegrationTest
  HEADERS = {
    "CONTENT_TYPE" => "application/json",
    "ACCEPT" => "application/json",
    "MCP-Protocol-Version" => "2025-11-25"
  }.freeze

  test "initializes the MCP server" do
    post_mcp(
      jsonrpc: "2.0",
      id: 1,
      method: "initialize",
      params: {
        protocolVersion: "2025-11-25",
        capabilities: {},
        clientInfo: { name: "integration-test", version: "1.0.0" }
      }
    )

    assert_response :success
    assert_equal "ruby_graphql_mcp_poc", response.parsed_body.dig("result", "serverInfo", "name")
  end

  test "lists tools generated from committed GraphQL operations" do
    post_mcp(jsonrpc: "2.0", id: 2, method: "tools/list", params: {})

    assert_response :success
    tools = response.parsed_body.dig("result", "tools")
    assert_equal [ "list_products", "rename_product" ], tools.map { |tool| tool.fetch("name") }
    assert_equal [ "id", "name" ], tools.last.dig("inputSchema", "required")
  end

  test "executes a generated GraphQL tool" do
    post_mcp(
      jsonrpc: "2.0",
      id: 3,
      method: "tools/call",
      params: { name: "list_products", arguments: { query: "dock" } }
    )

    assert_response :success
    products = response.parsed_body.dig("result", "structuredContent", "data", "products")
    assert_equal [ "USB-C Dock" ], products.map { |product| product.fetch("name") }
  end

  private

  def post_mcp(payload)
    post "/mcp", params: JSON.generate(payload), headers: HEADERS
  end
end
