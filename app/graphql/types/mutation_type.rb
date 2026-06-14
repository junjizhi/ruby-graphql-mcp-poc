module Types
  class MutationType < BaseObject
    field :rename_product, ProductType, null: false, description: "Rename an existing product." do
      argument :id, ID, required: true
      argument :name, String, required: true
    end

    def rename_product(id:, name:)
      Catalog.rename(id: id, name: name) || raise(GraphQL::ExecutionError, "Product not found")
    end
  end
end
