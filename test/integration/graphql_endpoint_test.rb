require "test_helper"

class GraphqlEndpointTest < ActionDispatch::IntegrationTest
  test "queries products over HTTP" do
    post "/graphql", params: {
      query: "{ products { id name priceCents } }"
    }, as: :json

    assert_response :success
    assert_equal 3, response.parsed_body.dig("data", "products").size
    assert_equal "Mechanical Keyboard", response.parsed_body.dig("data", "products", 0, "name")
  end

  test "mutates products over HTTP" do
    post "/graphql", params: {
      query: <<~GRAPHQL,
        mutation Rename($id: ID!, $name: String!) {
          renameProduct(id: $id, name: $name) { id name }
        }
      GRAPHQL
      variables: { id: "p-1", name: "Quiet Keyboard" }
    }, as: :json

    assert_response :success
    assert_equal "Quiet Keyboard", response.parsed_body.dig("data", "renameProduct", "name")
  end
end
