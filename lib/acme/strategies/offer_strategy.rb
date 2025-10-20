# frozen_string_literal: true

module Acme
  module Strategies
    # Abstract base class for offer/discount calculation strategies
    #
    # Subclasses must implement the {#apply} method
    #
    # @example Creating a custom offer
    #   class PercentageDiscount < OfferStrategy
    #     def initialize(percentage, product_codes: nil)
    #       @percentage = percentage
    #       @product_codes = product_codes
    #     end
    #
    #     def apply(items)
    #       eligible = @product_codes ?
    #         items.select { |i| @product_codes.include?(i.code) } :
    #         items
    #       eligible.sum(&:price) * @percentage
    #     end
    #   end
    class OfferStrategy
      # Calculate discount amount for given items
      #
      # @param items [Array<Product>] products in the basket
      # @return [BigDecimal] total discount amount
      # @raise [NotImplementedError] if not implemented by subclass
      def apply(items)
        raise NotImplementedError, "#{self.class} must implement #apply"
      end

      # Human-readable description of the offer
      #
      # @return [String] offer description
      def description
        self.class.name
      end
    end
  end
end
