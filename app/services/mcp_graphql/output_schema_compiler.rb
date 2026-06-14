module McpGraphql
  class OutputSchemaCompiler
    SCALAR_SCHEMAS = InputSchemaCompiler::SCALAR_SCHEMAS

    def initialize(schema:)
      @schema = schema
    end

    def compile(definition)
      root_type = definition.operation_type == "mutation" ? @schema.mutation : @schema.query
      data_schema = compile_selection_set(root_type, definition.selections)

      {
        type: "object",
        properties: {
          # `data` is nullable even when every selected field is non-null: a GraphQL
          # field error nulls its nearest nullable ancestor, and propagation bubbles up
          # to `data` itself when no nullable field intervenes. The result envelope must
          # therefore accept `{ "data": null, "errors": [...] }` alongside the success shape.
          data: { anyOf: [ data_schema, { type: "null" } ] },
          errors: { type: "array", items: { type: "object" } },
          extensions: { type: "object" }
        },
        required: [ "data" ],
        additionalProperties: false
      }
    end

    private

    def compile_selection_set(parent_type, selections)
      properties = selections.to_h do |selection|
        unless selection.is_a?(GraphQL::Language::Nodes::Field)
          raise ValidationError, "The POC output compiler supports field selections only"
        end

        field = parent_type.fields.fetch(selection.name)
        response_name = selection.alias || selection.name
        [ response_name, compile_type(field.type, selection.selections) ]
      end

      { type: "object", properties: properties, required: properties.keys, additionalProperties: false }
    end

    def compile_type(type, selections)
      return compile_non_null(type.of_type, selections) if type.non_null?

      { anyOf: [ compile_non_null(type, selections), { type: "null" } ] }
    end

    def compile_non_null(type, selections)
      return { type: "array", items: compile_type(type.of_type, selections) } if type.list?

      named_type = type.unwrap
      return SCALAR_SCHEMAS.fetch(named_type.graphql_name, { type: "string" }) if named_type.kind.scalar?
      return { type: "string", enum: named_type.enum_values.map(&:graphql_name) } if named_type.kind.enum?
      return compile_selection_set(named_type, selections) if named_type.kind.object?

      raise ValidationError, "The POC output compiler does not support #{named_type.kind.name} outputs"
    end
  end
end
