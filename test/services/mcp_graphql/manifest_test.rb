require "test_helper"

class McpGraphqlManifestTest < ActiveSupport::TestCase
  test "the committed manifest is deterministic and current" do
    expected = Rails.root.join("config/mcp_tools.json").read

    assert_equal expected, McpGraphql::Manifest.new.to_json
  end
end
