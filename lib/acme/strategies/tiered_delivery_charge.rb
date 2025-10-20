# frozen_string_literal: true

module Acme
  module Strategies
    # Calculates delivery charge based on tiered thresholds
    #
    # Rules are evaluated from highest to lowest threshold.
    # The first matching rule determines the delivery charge.
    #
    # @example
    #   rules = [
    #     { threshold: 90, charge: 0 },      # Free delivery >= $90
    #     { threshold: 50, charge: 2.95 },   # $2.95 for >= $50
    #     { threshold: 0, charge: 4.95 }     # $4.95 for < $50
    #   ]
    #   strategy = TieredDeliveryCharge.new(rules)
    #   strategy.calculate(100) # => 0 (free delivery)
    #   strategy.calculate(60)  # => 2.95
    #   strategy.calculate(30)  # => 4.95
    class TieredDeliveryCharge < DeliveryStrategy
      # @param rules [Array<Hash>] array of rule hashes with :threshold and :charge keys
      def initialize(rules)
        @rules = validate_and_sort_rules(rules)
      end

      # Calculate delivery charge based on subtotal
      #
      # @param subtotal [Numeric] order subtotal after discounts
      # @return [BigDecimal] delivery charge
      def calculate(subtotal)
        subtotal_decimal = subtotal.to_d

        matching_rule = @rules.find { |rule| subtotal_decimal >= rule[:threshold] }

        matching_rule ? matching_rule[:charge].to_d : BigDecimal('0')
      end

      # @return [Array<Hash>] the delivery rules
      def rules
        @rules.dup
      end

      private

      def validate_and_sort_rules(rules)
        raise ArgumentError, 'Rules must be an array' unless rules.is_a?(Array)
        raise ArgumentError, 'Rules cannot be empty' if rules.empty?

        rules.each do |rule|
          validate_rule!(rule)
        end

        # Sort by threshold descending (highest first)
        rules_map = rules.map do |rule|
          {
            threshold: rule[:threshold].to_d,
            charge: rule[:charge].to_d
          }
        end
        rules_map.sort_by { |rule| -rule[:threshold] }
      end

      def validate_rule!(rule)
        unless rule.is_a?(Hash) && rule.key?(:threshold) && rule.key?(:charge)
          raise ArgumentError, 'Each rule must have :threshold and :charge keys'
        end

        raise ArgumentError, 'Threshold must be non-negative' if rule[:threshold].to_f.negative?
        raise ArgumentError, 'Charge must be non-negative' if rule[:charge].to_f.negative?
      end
    end
  end
end
