require "yaml"

module McpGraphql
  class Registry
    class << self
      def default
        new(
          schema: PocSchema,
          operations_path: Rails.root.join("app/graphql/mcp_operations"),
          metadata_path: Rails.root.join("config/mcp_tools.yml")
        )
      end
    end

    attr_reader :schema

    def initialize(schema:, operations_path:, metadata_path:)
      @schema = schema
      @operations_path = Pathname(operations_path)
      @metadata_path = Pathname(metadata_path)
    end

    def operations
      @operations ||= load_operations
    end

    private

    def load_operations
      metadata = YAML.safe_load_file(@metadata_path, aliases: false)
      paths = @operations_path.glob("*.graphql").sort
      raise ValidationError, "No MCP GraphQL operations found in #{@operations_path}" if paths.empty?

      operations = paths.map { |path| load_operation(path, metadata) }
      operation_names = operations.map(&:name)
      tool_names = operations.map(&:tool_name)
      raise ValidationError, "GraphQL operation names must be unique" unless operation_names.uniq.size == operation_names.size
      raise ValidationError, "MCP tool names must be unique" unless tool_names.uniq.size == tool_names.size

      unknown_metadata = metadata.keys - operation_names
      raise ValidationError, "Metadata exists for unknown operations: #{unknown_metadata.join(', ')}" if unknown_metadata.any?

      operations
    end

    def load_operation(path, metadata)
      source = path.read
      document = GraphQL.parse(source, filename: path.to_s)
      definitions = document.definitions.grep(GraphQL::Language::Nodes::OperationDefinition)
      unless definitions.one? && document.definitions.one?
        raise ValidationError, "#{path}: expected exactly one named GraphQL operation"
      end

      definition = definitions.first
      raise ValidationError, "#{path}: operation must have a name" if definition.name.blank?

      validation_errors = schema.validate(document)
      if validation_errors.any?
        messages = validation_errors.map { |error| error.to_h.fetch("message") }
        raise ValidationError, "#{path}:\n- #{messages.join("\n- ")}"
      end

      config = metadata.fetch(definition.name) do
        raise ValidationError, "#{path}: missing config/mcp_tools.yml entry for #{definition.name}"
      end

      Operation.new(
        path: path,
        source: source,
        document: document,
        definition: definition,
        description: leading_description(source),
        tool_name: config.fetch("name"),
        annotations: config.fetch("annotations", {}).transform_keys(&:to_sym),
        input_schema: InputSchemaCompiler.new(schema: schema).compile(definition),
        output_schema: OutputSchemaCompiler.new(schema: schema).compile(definition)
      )
    rescue GraphQL::ParseError => e
      raise ValidationError, "#{path}: #{e.message}"
    end

    def leading_description(source)
      comments = source.lines.take_while { |line| line.strip.empty? || line.lstrip.start_with?("#") }
        .filter_map { |line| line.sub(/^\s*#\s?/, "").strip.presence }
      comments.join(" ").presence || "Execute a committed GraphQL operation."
    end
  end
end
