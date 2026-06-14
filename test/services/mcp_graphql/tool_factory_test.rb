require "test_helper"

class McpGraphqlToolFactoryTest < ActiveSupport::TestCase
  test "executes the committed operation through the GraphQL schema" do
    registry = McpGraphql::Registry.default
    operation = registry.operations.find { |candidate| candidate.name == "RenameProduct" }
    tool = McpGraphql::ToolFactory.new(schema: registry.schema).build(operation)

    response = tool.call(id: "p-2", name: "Travel Dock")

    assert_equal "Travel Dock", response.structured_content.dig("data", "renameProduct", "name")
    assert_equal "Travel Dock", Catalog.find("p-2").name
  end
end
