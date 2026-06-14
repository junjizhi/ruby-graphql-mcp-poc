class Catalog
  INITIAL_PRODUCTS = [
    Product.new(id: "p-1", name: "Mechanical Keyboard", description: "A compact keyboard with tactile switches.", price_cents: 12_900),
    Product.new(id: "p-2", name: "USB-C Dock", description: "A dock with display, network, and USB ports.", price_cents: 8_900),
    Product.new(id: "p-3", name: "Laptop Stand", description: "An adjustable aluminum laptop stand.", price_cents: 4_900)
  ].freeze

  class << self
    def products(query: nil)
      mutex.synchronize do
        results = records.values
        next results if query.blank?

        term = query.downcase
        results.select { |product| product.name.downcase.include?(term) }
      end
    end

    def find(id)
      mutex.synchronize { records[id] }
    end

    def rename(id:, name:)
      mutex.synchronize do
        product = records[id]
        return unless product

        records[id] = product.with(name: name)
      end
    end

    def reset!
      mutex.synchronize do
        @records = INITIAL_PRODUCTS.to_h { |product| [ product.id, product ] }
      end
    end

    private

    def records
      @records ||= INITIAL_PRODUCTS.to_h { |product| [ product.id, product ] }
    end

    def mutex
      @mutex ||= Mutex.new
    end
  end
end
