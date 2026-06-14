module McpGraphql
  class ToolFactory
    def initialize(schema:)
      @schema = schema
    end

    def build(operation)
      schema = @schema
      MCP::Tool.define(
        name: operation.tool_name,
        title: operation.name,
        description: operation.description,
        input_schema: operation.input_schema,
        output_schema: operation.output_schema,
        annotations: operation.annotations
      ) do |server_context: nil, **arguments|
        result = schema.execute(
          document: operation.document,
          operation_name: operation.name,
          variables: arguments.transform_keys(&:to_s),
          context: { invoked_via_mcp: !server_context.nil? }
        ).to_h

        MCP::Tool::Response.new(
          [ { type: "text", text: JSON.generate(result) } ],
          structured_content: result
        )
      end
    end
  end
end
