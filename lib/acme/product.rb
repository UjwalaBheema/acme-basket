# frozen_string_literal: true

module Acme
  # Represents a product in the catalogue
  #
  # @example
  #   product = Acme::Product.new(code: 'R01', price: 32.95, name: 'Red Widget')
  #   product.code  # => 'R01'
  #   product.price # => BigDecimal('32.95')
  class Product
    attr_reader :code, :name

    # @param code [String] unique product identifier
    # @param price [Numeric] product price (converted to BigDecimal)
    # @param name [String] product display name
    # @raise [InvalidProductError] if attributes are invalid
    def initialize(code:, price:, name:)
      validate_attributes!(code, price, name)

      @code = code.to_s.strip
      @price = price.to_d # Convert to BigDecimal for precision
      @name = name.to_s.strip
    end

    # @return [BigDecimal] product price
    attr_reader :price

    # @return [String] string representation
    def to_s
      "#{name} (#{code}): $#{format('%.2f', price)}"
    end

    # @return [Hash] hash representation
    def to_h
      { code: code, name: name, price: price.to_f }
    end

    private

    def validate_attributes!(code, price, name)
      raise InvalidProductError, 'Product code cannot be blank' if code.to_s.strip.empty?
      raise InvalidProductError, 'Product name cannot be blank' if name.to_s.strip.empty?
      raise InvalidProductError, 'Product price must be positive' unless price.to_f.positive?
    end
  end
end
