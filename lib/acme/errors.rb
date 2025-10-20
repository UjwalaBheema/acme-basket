# frozen_string_literal: true

module Acme
  # Base error class for all Acme errors
  class Error < StandardError; end

  # Raised when a product is not found in the catalogue
  class ProductNotFoundError < Error
    attr_reader :product_code

    def initialize(product_code)
      @product_code = product_code
      super("Product '#{product_code}' not found in catalogue")
    end
  end

  # Raised when a product has invalid attributes
  class InvalidProductError < Error; end

  # Raised when basket operations fail
  class BasketError < Error; end
end
