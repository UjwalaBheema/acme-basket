# frozen_string_literal: true

module Acme
  module Strategies
    # Percentage-based discount on all items or specific products
    #
    # @example 10% off everything
    #   offer = PercentageDiscount.new(0.10)
    #
    # @example 20% off specific products
    #   offer = PercentageDiscount.new(0.20, product_codes: ['R01', 'G01'])
    class PercentageDiscount < OfferStrategy
      def initialize(percentage, product_codes: nil)
        raise ArgumentError, 'Percentage must be between 0 and 1' unless percentage.between?(0, 1)

        @percentage = percentage.to_d
        @product_codes = product_codes
      end

      def apply(items)
        eligible_items = filter_eligible_items(items)

        (eligible_items.sum(&:price) * @percentage).round(2)
      end

      def description
        scope = @product_codes ? @product_codes.join(', ') : 'all products'
        "#{(@percentage * 100).to_i}% off #{scope}"
      end

      private

      def filter_eligible_items(items)
        return items unless @product_codes

        items.select { |item| @product_codes.include?(item.code) }
      end
    end

    # Buy X items, get Y items free
    #
    # @example Buy 2, get 1 free
    #   offer = BuyXGetYFree.new('B01', buy: 2, get: 1)
    class BuyXGetYFree < OfferStrategy
      def initialize(product_code, buy:, get:)
        raise ArgumentError, 'Buy must be positive' unless buy.positive?
        raise ArgumentError, 'Get must be positive' unless get.positive?

        @product_code = product_code
        @buy = buy
        @get = get
      end

      def apply(items)
        matching_items = items.select { |item| item.code == @product_code }
        return BigDecimal('0') if matching_items.length < (@buy + @get)

        sets = matching_items.length / (@buy + @get)
        (sets * @get * matching_items.first.price).round(2)
      end
    end

    # Bundle discount: Buy specific products together and save
    #
    # @example Red + Green widget bundle saves $5
    #   offer = BundleDiscount.new(['R01', 'G01'], 5.00)
    class BundleDiscount < OfferStrategy
      def initialize(product_codes, discount_amount)
        raise ArgumentError, 'Bundle must have at least 2 products' if product_codes.length < 2
        raise ArgumentError, 'Discount must be positive' unless discount_amount.positive?

        @product_codes = product_codes.sort
        @discount_amount = discount_amount.to_d
      end

      def apply(items)
        # Count how many complete bundles can be made
        product_counts = items.group_by(&:code).transform_values(&:count)

        complete_bundles = @product_codes.map { |code| product_counts[code] || 0 }.min

        (complete_bundles * @discount_amount).round(2)
      end
    end

    # Tiered discount based on quantity of specific product
    #
    # @example Volume pricing for Blue widgets
    #   tiers = [
    #     { min_quantity: 10, discount_per_item: 0.50 },
    #     { min_quantity: 5, discount_per_item: 0.25 }
    #   ]
    #   offer = QuantityDiscount.new('B01', tiers)
    class QuantityDiscount < OfferStrategy
      def initialize(product_code, tiers)
        @product_code = product_code
        @tiers = tiers.sort_by { |t| -t[:min_quantity] }
      end

      def apply(items)
        matching_items = items.select { |item| item.code == @product_code }
        return BigDecimal('0') if matching_items.empty?

        quantity = matching_items.length
        tier = @tiers.find { |t| quantity >= t[:min_quantity] }

        return BigDecimal('0') unless tier

        (quantity * tier[:discount_per_item].to_d).round(2)
      end
    end

    # Minimum spend offer: Spend X, get Y off
    #
    # @example Spend $100, get $10 off
    #   offer = MinimumSpendDiscount.new(100, 10)
    class MinimumSpendDiscount < OfferStrategy
      def initialize(minimum_spend, discount_amount)
        @minimum_spend = minimum_spend.to_d
        @discount_amount = discount_amount.to_d
      end

      def apply(items)
        total = items.sum(&:price)
        total >= @minimum_spend ? @discount_amount.round(2) : BigDecimal('0')
      end
    end

    # Free delivery strategy (no charge regardless of amount)
    class FreeDelivery < DeliveryStrategy
      def calculate(_subtotal)
        BigDecimal('0')
      end
    end

    # Flat rate delivery (same charge for all orders)
    class FlatRateDelivery < DeliveryStrategy
      def initialize(rate)
        raise ArgumentError, 'Rate must be non-negative' if rate.negative?

        @rate = rate.to_d
      end

      def calculate(_subtotal)
        @rate
      end
    end
  end
end
