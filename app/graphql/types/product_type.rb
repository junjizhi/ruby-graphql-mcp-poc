module Types
  class ProductType < BaseObject
    description "A product in the example catalog."

    field :id, ID, null: false
    field :name, String, null: false
    field :description, String, null: false
    field :price_cents, Integer, null: false
  end
end
