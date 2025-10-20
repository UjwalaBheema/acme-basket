# frozen_string_literal: true

module Acme
  # Factory for creating pre-configured baskets
  #
  # Provides convenience methods for creating baskets with standard
  # Acme Widget Co configurations.
  #
  # @example
  #   basket = Acme::BasketFactory.create_standard_basket
  #   basket.add('R01')
  class BasketFactory
    # Create a basket with standard Acme Widget Co configuration
    #
    # Products: R01 ($32.95), G01 ($24.95), B01 ($7.95)
    # Delivery: <$50 = $4.95, $50-89.99 = $2.95, $90+ = free
    # Offers: Buy one R01, get second half price
    #
    # @return [Basket] configured basket
    def self.create_standard_basket
      new.create_standard_basket
    end

    # Create a basket with custom configuration
    #
    # @param products [Array<Product>] custom products
    # @param delivery_rules [Array<Hash>] custom delivery rules
    # @param offers [Array<OfferStrategy>] custom offers
    # @return [Basket] configured basket
    def self.create_basket(products:, delivery_rules:, offers: [])
      catalogue = ProductCatalogue.new(products)
      delivery = Strategies::TieredDeliveryCharge.new(delivery_rules)

      Basket.new(
        catalogue: catalogue,
        delivery_strategy: delivery,
        offer_strategies: offers
      )
    end

    # @return [ProductCatalogue] standard Acme product catalogue
    def self.standard_catalogue
      products = [
        Product.new(code: 'R01', price: 32.95, name: 'Red Widget'),
        Product.new(code: 'G01', price: 24.95, name: 'Green Widget'),
        Product.new(code: 'B01', price: 7.95, name: 'Blue Widget')
      ]
      ProductCatalogue.new(products)
    end

    # @return [TieredDeliveryCharge] standard delivery strategy
    def self.standard_delivery
      rules = [
        { threshold: 90, charge: 0 },
        { threshold: 50, charge: 2.95 },
        { threshold: 0, charge: 4.95 }
      ]
      Strategies::TieredDeliveryCharge.new(rules)
    end

    # @return [Array<OfferStrategy>] standard offers
    def self.standard_offers
      [Strategies::BuyOneGetSecondHalfPrice.new('R01')]
    end

    # Create basket with standard configuration
    #
    # @return [Basket] configured basket
    def create_standard_basket
      Basket.new(
        catalogue: self.class.standard_catalogue,
        delivery_strategy: self.class.standard_delivery,
        offer_strategies: self.class.standard_offers
      )
    end
  end
end
