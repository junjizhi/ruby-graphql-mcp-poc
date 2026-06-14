require "test_helper"
require "tmpdir"

class McpGraphqlRegistryTest < ActiveSupport::TestCase
  test "loads committed operations and compiles their contracts" do
    operations = McpGraphql::Registry.default.operations

    assert_equal [ "ListProducts", "RenameProduct" ], operations.map(&:name)
    assert_equal [ "list_products", "rename_product" ], operations.map(&:tool_name)
    assert_equal [ "id", "name" ], operations.last.input_schema.fetch(:required)
    assert_equal "integer", operations.first.output_schema.dig(:properties, :data, :anyOf, 0, :properties, "products", :items, :properties, "priceCents", :type)
  end

  test "rejects a committed operation after an incompatible schema change" do
    broken_product_type = Class.new(GraphQL::Schema::Object) do
      graphql_name "Product"
      field :id, GraphQL::Types::ID, null: false
      field :title, String, null: false
      field :price_cents, Integer, null: false
    end
    broken_query_type = Class.new(GraphQL::Schema::Object) do
      graphql_name "Query"
      field :products, [ broken_product_type ], null: false do
        argument :query, String, required: false
      end
    end
    broken_schema = Class.new(GraphQL::Schema) do
      query broken_query_type
    end

    Dir.mktmpdir do |directory|
      operations_path = Pathname(directory).join("operations")
      operations_path.mkpath
      FileUtils.cp(Rails.root.join("app/graphql/mcp_operations/list_products.graphql"), operations_path)
      metadata_path = Pathname(directory).join("mcp_tools.yml")
      metadata_path.write(<<~YAML)
        ListProducts:
          name: list_products
      YAML

      error = assert_raises(McpGraphql::ValidationError) do
        McpGraphql::Registry.new(
          schema: broken_schema,
          operations_path: operations_path,
          metadata_path: metadata_path
        ).operations
      end

      assert_includes error.message, "Field 'name' doesn't exist on type 'Product'"
    end
  end
end
