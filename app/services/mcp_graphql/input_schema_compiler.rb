module McpGraphql
  class InputSchemaCompiler
    SCALAR_SCHEMAS = {
      "Boolean" => { type: "boolean" },
      "Float" => { type: "number" },
      "ID" => { type: "string" },
      "Int" => { type: "integer" },
      "String" => { type: "string" }
    }.freeze

    def initialize(schema:)
      @schema = schema
    end

    def compile(definition)
      properties = definition.variables.to_h do |variable|
        [ variable.name, compile_ast_type(variable.type, nullable: !non_null_ast?(variable.type)) ]
      end
      required = definition.variables.filter_map do |variable|
        variable.name if non_null_ast?(variable.type) && variable.default_value.nil?
      end

      object_schema(properties, required)
    end

    private

    def compile_ast_type(ast_type, nullable:)
      schema = case ast_type
      when GraphQL::Language::Nodes::NonNullType
        return compile_ast_type(ast_type.of_type, nullable: false)
      when GraphQL::Language::Nodes::ListType
        { type: "array", items: compile_ast_type(ast_type.of_type, nullable: !non_null_ast?(ast_type.of_type)) }
      when GraphQL::Language::Nodes::TypeName
        compile_named_type(@schema.types.fetch(ast_type.name))
      else
        raise ValidationError, "Unsupported GraphQL input type: #{ast_type.class}"
      end

      nullable ? { anyOf: [ schema, { type: "null" } ] } : schema
    end

    def compile_named_type(type)
      return SCALAR_SCHEMAS.fetch(type.graphql_name, { type: "string" }) if type.kind.scalar?
      return { type: "string", enum: type.enum_values.map(&:graphql_name) } if type.kind.enum?
      return compile_input_object(type) if type.kind.input_object?

      raise ValidationError, "#{type.graphql_name} cannot be used as an MCP tool input"
    end

    def compile_input_object(type)
      properties = type.arguments.values.to_h do |argument|
        [ argument.graphql_name, compile_runtime_type(argument.type) ]
      end
      required = type.arguments.values.filter_map do |argument|
        argument.graphql_name if argument.type.non_null? && !argument.default_value?
      end

      object_schema(properties, required)
    end

    def compile_runtime_type(type)
      return compile_runtime_type(type.of_type) if type.non_null?

      schema = if type.list?
        { type: "array", items: compile_runtime_type(type.of_type) }
      else
        compile_named_type(type.unwrap)
      end
      { anyOf: [ schema, { type: "null" } ] }
    end

    def non_null_ast?(type)
      type.is_a?(GraphQL::Language::Nodes::NonNullType)
    end

    def object_schema(properties, required)
      schema = { type: "object", properties: properties, additionalProperties: false }
      schema[:required] = required if required.any?
      schema
    end
  end
end
