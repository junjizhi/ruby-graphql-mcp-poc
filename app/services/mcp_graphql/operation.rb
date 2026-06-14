module McpGraphql
  Operation = Data.define(
    :path,
    :source,
    :document,
    :definition,
    :description,
    :tool_name,
    :annotations,
    :input_schema,
    :output_schema
  ) do
    def name
      definition.name
    end

    def operation_type
      definition.operation_type
    end
  end
end
