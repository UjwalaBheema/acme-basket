# frozen_string_literal: true

module Acme
  # Manages a collection of products with fast lookup by code
  #
  # @example
  #   products = [
  #     Acme::Product.new(code: 'R01', price: 32.95, name: 'Red Widget'),
  #     Acme::Product.new(code: 'G01', price: 24.95, name: 'Green Widget')
  #   ]
  #   catalogue = Acme::ProductCatalogue.new(products)
  #   catalogue.find('R01') # => Product instance
  class ProductCatalogue
    # @param products [Array<Product>] list of products
    def initialize(products)
      @products = build_product_index(products)
    end

    # Find a product by code
    #
    # @param code [String] product code to search for
    # @return [Product] the found product
    # @raise [ProductNotFoundError] if product doesn't exist
    def find(code)
      normalized_code = code.to_s.strip
      @products.fetch(normalized_code) do
        raise ProductNotFoundError, normalized_code
      end
    end

    # Check if a product exists
    #
    # @param code [String] product code to check
    # @return [Boolean] true if product exists
    def exists?(code)
      @products.key?(code.to_s.strip)
    end

    # @return [Array<Product>] all products in the catalogue
    def all
      @products.values
    end

    # @return [Integer] number of products in catalogue
    def count
      @products.size
    end

    # @return [Array<String>] all product codes
    def codes
      @products.keys
    end

    private

    def build_product_index(products)
      products.each_with_object({}) do |product, hash|
        raise InvalidProductError, 'All items must be Product instances' unless product.is_a?(Product)

        hash[product.code] = product
      end
    end
  end
end
