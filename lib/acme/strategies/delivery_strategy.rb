# frozen_string_literal: true

module Acme
  module Strategies
    # Abstract base class for delivery charge calculation strategies
    #
    # Subclasses must implement the {#calculate} method
    #
    # @example Creating a custom delivery strategy
    #   class FlatRateDelivery < DeliveryStrategy
    #     def initialize(rate)
    #       @rate = rate
    #     end
    #
    #     def calculate(subtotal)
    #       @rate
    #     end
    #   end
    class DeliveryStrategy
      # Calculate delivery charge based on subtotal
      #
      # @param subtotal [BigDecimal] order subtotal after discounts
      # @return [BigDecimal] delivery charge amount
      # @raise [NotImplementedError] if not implemented by subclass
      def calculate(subtotal)
        raise NotImplementedError, "#{self.class} must implement #calculate"
      end
    end
  end
end
