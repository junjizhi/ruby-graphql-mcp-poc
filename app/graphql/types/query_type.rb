module Types
  class QueryType < BaseObject
    field :product, ProductType, null: true, description: "Find one product by ID." do
      argument :id, ID, required: true
    end

    field :products, [ ProductType ], null: false, description: "List products, optionally filtered by name." do
      argument :query, String, required: false
    end

    def product(id:)
      Catalog.find(id)
    end

    def products(query: nil)
      Catalog.products(query: query)
    end
  end
end
