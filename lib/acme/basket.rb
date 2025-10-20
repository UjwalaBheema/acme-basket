# frozen_string_literal: true

module Acme
  # Shopping basket that calculates totals with delivery and offers
  #
  # The basket coordinates between the product catalogue, delivery rules,
  # and offer strategies using dependency injection.
  #
  # @example Basic usage
  #   basket = Acme::Basket.new(
  #     catalogue: catalogue,
  #     delivery_strategy: delivery,
  #     offer_strategies: [offer]
  #   )
  #   basket.add('R01')
  #   basket.add('G01')
  #   basket.total # => 60.85
  class Basket
    # @param catalogue [ProductCatalogue] product catalogue for lookups
    # @param delivery_strategy [DeliveryStrategy] strategy for calculating delivery
    # @param offer_strategies [Array<OfferStrategy>] array of offer strategies
    def initialize(catalogue:, delivery_strategy:, offer_strategies: [])
      validate_dependencies!(catalogue, delivery_strategy, offer_strategies)

      @catalogue = catalogue
      @delivery_strategy = delivery_strategy
      @offer_strategies = offer_strategies
      @items = []
    end

    # Add a product to the basket
    #
    # @param product_code [String] code of product to add
    # @return [self] returns self for method chaining
    # @raise [ProductNotFoundError] if product doesn't exist
    def add(product_code)
      product = @catalogue.find(product_code)
      @items << product
      self
    end

    # Calculate total cost including delivery and offers
    #
    # Calculation order:
    # 1. Calculate subtotal (sum of all item prices)
    # 2. Apply offers to get total discount
    # 3. Calculate discounted subtotal
    # 4. Calculate delivery based on discounted subtotal
    # 5. Return final total
    #
    # @return [BigDecimal] total cost rounded to 2 decimal places
    def total
      subtotal = calculate_subtotal
      discount = calculate_total_discount
      discounted_subtotal = subtotal - discount
      delivery = @delivery_strategy.calculate(discounted_subtotal)

      final_total = discounted_subtotal + delivery
      final_total.round(3)
    end

    # Get detailed breakdown of the basket
    #
    # @return [Hash] breakdown with subtotal, discounts, delivery, and total
    def breakdown
      subtotal = calculate_subtotal
      discount = calculate_total_discount
      discounted_subtotal = subtotal - discount
      delivery = @delivery_strategy.calculate(discounted_subtotal)
      total_amount = (discounted_subtotal + delivery).round(2)

      {
        items_count: @items.length,
        subtotal: subtotal.round(2),
        discount: discount.round(2),
        discounted_subtotal: discounted_subtotal.round(2),
        delivery: delivery.round(2),
        total: total_amount.round(2)
      }
    end

    # @return [Array<Product>] all items in the basket
    def items
      @items.dup
    end

    # @return [Integer] number of items in basket
    def items_count
      @items.length
    end

    # Clear all items from basket
    #
    # @return [self] returns self for method chaining
    def clear
      @items = []
      self
    end

    # @return [Boolean] true if basket is empty
    def empty?
      @items.empty?
    end

    private

    def validate_dependencies!(catalogue, delivery_strategy, offer_strategies)
      raise ArgumentError, 'catalogue must be a ProductCatalogue instance' unless catalogue.is_a?(ProductCatalogue)

      unless delivery_strategy.is_a?(Strategies::DeliveryStrategy)
        raise ArgumentError, 'delivery_strategy must be a DeliveryStrategy instance'
      end

      raise ArgumentError, 'offer_strategies must be an array' unless offer_strategies.is_a?(Array)

      offer_strategies.each do |strategy|
        unless strategy.is_a?(Strategies::OfferStrategy)
          raise ArgumentError, 'all offer_strategies must be OfferStrategy instances'
        end
      end
    end

    def calculate_subtotal
      @items.sum(&:price)
    end

    def calculate_total_discount
      @offer_strategies.sum { |strategy| strategy.apply(@items) }
    end
  end
end
