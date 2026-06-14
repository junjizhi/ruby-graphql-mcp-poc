require "digest"

module McpGraphql
  class Manifest
    def initialize(registry: Registry.default)
      @registry = registry
    end

    def to_h
      {
        "schema_sha256" => Digest::SHA256.hexdigest(@registry.schema.to_definition),
        "tools" => @registry.operations.map { |operation| tool_entry(operation) }
      }
    end

    def to_json
      JSON.pretty_generate(to_h) + "\n"
    end

    private

    def tool_entry(operation)
      {
        "name" => operation.tool_name,
        "graphql_operation" => operation.name,
        "operation_type" => operation.operation_type,
        "description" => operation.description,
        "operation_sha256" => Digest::SHA256.hexdigest(operation.source),
        "annotations" => operation.annotations.transform_keys(&:to_s),
        "input_schema" => operation.input_schema,
        "output_schema" => operation.output_schema
      }
    end
  end
end
