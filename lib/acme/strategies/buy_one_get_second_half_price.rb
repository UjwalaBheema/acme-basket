# frozen_string_literal: true

module Acme
  module Strategies
    # Buy one product, get the second at half price
    #
    # This offer applies to pairs of the specified product.
    # For odd quantities, the last item is full price.
    #
    # @example
    #   # 2 items: first full price, second half price
    #   # 3 items: first full, second half, third full
    #   # 4 items: (first full, second half), (third full, fourth half)
    #
    #   offer = BuyOneGetSecondHalfPrice.new('R01')
    #   items = [red_widget, red_widget, red_widget]
    #   discount = offer.apply(items) # => 16.475 (one item at half price)
    class BuyOneGetSecondHalfPrice < OfferStrategy
      DISCOUNT_RATE = BigDecimal('0.5')

      # @param product_code [String] code of product this offer applies to
      def initialize(product_code)
        raise ArgumentError, 'Product code cannot be blank' if product_code.to_s.strip.empty?

        @product_code = product_code.to_s.strip
      end

      # Calculate total discount for eligible items
      #
      # @param items [Array<Product>] all items in the basket
      # @return [BigDecimal] total discount amount
      def apply(items)
        matching_items = items.select { |item| item.code == @product_code }

        return BigDecimal('0') if matching_items.length < 2

        # binding.pry
        calculate_discount(matching_items)
      end

      # @return [String] human-readable offer description
      def description
        "Buy one #{@product_code}, get the second half price"
      end

      # @return [String] product code this offer applies to
      attr_reader :product_code

      private

      def calculate_discount(matching_items)
        pairs_count = matching_items.length / 2
        discount = BigDecimal('0')

        pairs_count.times do |i|
          # Apply discount to the second item in each pair
          second_item_index = (i * 2) + 1
          discount += matching_items[second_item_index].price * DISCOUNT_RATE
        end

        discount.round(2)
      end
    end
  end
end
