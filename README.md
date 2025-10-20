
# DeliveryStrategy Implementation Guide

Complete guide to implementing and extending delivery strategies in the Acme Basket system.

---

## Table of Contents

1. [Base Strategy Interface](#base-strategy-interface)
2. [Built-in Implementations](#built-in-implementations)
3. [Creating Custom Strategies](#creating-custom-strategies)
4. [Usage Examples](#usage-examples)
5. [Testing Strategies](#testing-strategies)
6. [Best Practices](#best-practices)

---

## Base Strategy Interface

### `DeliveryStrategy` (Abstract Base Class)

**File**: `lib/acme/strategies/delivery_strategy.rb`

```ruby
# frozen_string_literal: true

module Acme
  module Strategies
    # Abstract base class for delivery charge calculation strategies
    #
    # All delivery strategies must inherit from this class and implement
    # the {#calculate} method.
    #
    # @abstract Subclass and override {#calculate} to implement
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
```

**Key Points**:
- All delivery strategies inherit from this
- Must implement `calculate(subtotal)` method
- Must return BigDecimal
- Receives discounted subtotal (after offers applied)

---

## Built-in Implementations

### 1. TieredDeliveryCharge

**File**: `lib/acme/strategies/tiered_delivery_charge.rb`

Calculates delivery based on order value thresholds.

```ruby
# frozen_string_literal: true

module Acme
  module Strategies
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

        rules.each { |rule| validate_rule!(rule) }

        # Sort by threshold descending (highest first)
        rules.map do |rule|
          {
            threshold: rule[:threshold].to_d,
            charge: rule[:charge].to_d
          }
        end.sort_by { |rule| -rule[:threshold] }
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
```

**Usage**:
```ruby
# Standard Acme Widget Co delivery rules
rules = [
  { threshold: 90, charge: 0 },      # Free delivery >= $90
  { threshold: 50, charge: 2.95 },   # $2.95 for $50-$89.99
  { threshold: 0, charge: 4.95 }     # $4.95 for < $50
]

delivery = Acme::Strategies::TieredDeliveryCharge.new(rules)

delivery.calculate(100)  # => 0 (free)
delivery.calculate(60)   # => 2.95
delivery.calculate(30)   # => 4.95
```

---

### 2. FreeDelivery

**File**: `lib/acme/strategies/advanced_strategies.rb`

Always returns zero delivery charge.

```ruby
# Free delivery strategy (no charge regardless of amount)
class FreeDelivery < DeliveryStrategy
  def calculate(_subtotal)
    BigDecimal('0')
  end
end
```

**Usage**:
```ruby
delivery = Acme::Strategies::FreeDelivery.new

delivery.calculate(10)    # => 0
delivery.calculate(100)   # => 0
delivery.calculate(1000)  # => 0
```

**When to Use**:
- Promotional periods (free shipping weekend)
- Premium member benefits
- Special campaigns

---

### 3. FlatRateDelivery

**File**: `lib/acme/strategies/advanced_strategies.rb`

Charges the same rate regardless of order value.

```ruby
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
```

**Usage**:
```ruby
delivery = Acme::Strategies::FlatRateDelivery.new(5.99)

delivery.calculate(10)    # => 5.99
delivery.calculate(100)   # => 5.99
delivery.calculate(1000)  # => 5.99
```

**When to Use**:
- Simple pricing model
- Testing/development
- Local delivery zones

---

## Creating Custom Strategies

### Example 1: Distance-Based Delivery

```ruby
# frozen_string_literal: true

module Acme
  module Strategies
    class DistanceBasedDelivery < DeliveryStrategy
      RATE_PER_MILE = BigDecimal('0.50')
      BASE_CHARGE = BigDecimal('2.95')

      def initialize(distance_miles)
        raise ArgumentError, 'Distance must be positive' unless distance_miles.positive?
        @distance = BigDecimal(distance_miles.to_s)
      end

      def calculate(_subtotal)
        BASE_CHARGE + (@distance * RATE_PER_MILE)
      end

      def description
        "Distance-based: #{@distance} miles"
      end
    end
  end
end
```

**Usage**:
```ruby
# Customer is 10 miles away
delivery = Acme::Strategies::DistanceBasedDelivery.new(10)
delivery.calculate(50)  # => 7.95 ($2.95 + $5.00)
```

---

### Example 2: Peak Hours Surcharge

```ruby
# frozen_string_literal: true

module Acme
  module Strategies
    class PeakHoursSurcharge < DeliveryStrategy
      PEAK_HOURS = (17..19).freeze  # 5 PM - 7 PM
      PEAK_SURCHARGE = BigDecimal('3.00')

      def initialize(base_delivery_strategy, delivery_time: Time.now)
        @base_strategy = base_delivery_strategy
        @delivery_time = delivery_time
      end

      def calculate(subtotal)
        base_charge = @base_strategy.calculate(subtotal)
        
        if peak_hour?
          base_charge + PEAK_SURCHARGE
        else
          base_charge
        end
      end

      private

      def peak_hour?
        PEAK_HOURS.include?(@delivery_time.hour)
      end
    end
  end
end
```

**Usage**:
```ruby
base = Acme::Strategies::TieredDeliveryCharge.new(standard_rules)

# Order at 6 PM (peak hour)
peak_delivery = Acme::Strategies::PeakHoursSurcharge.new(
  base, 
  delivery_time: Time.new(2025, 1, 20, 18, 0, 0)
)

peak_delivery.calculate(60)  # => 5.95 ($2.95 base + $3.00 surcharge)

# Order at 2 PM (off-peak)
off_peak = Acme::Strategies::PeakHoursSurcharge.new(
  base,
  delivery_time: Time.new(2025, 1, 20, 14, 0, 0)
)

off_peak.calculate(60)  # => 2.95 (no surcharge)
```

---

### Example 3: Weight-Based Delivery

```ruby
# frozen_string_literal: true

module Acme
  module Strategies
    class WeightBasedDelivery < DeliveryStrategy
      BASE_CHARGE = BigDecimal('3.95')
      RATE_PER_KG = BigDecimal('1.50')
      FREE_SHIPPING_WEIGHT = BigDecimal('0.5')  # Under 0.5kg is free

      def initialize
        @total_weight = BigDecimal('0')
      end

      def add_item_weight(weight_kg)
        @total_weight += weight_kg.to_d
      end

      def calculate(_subtotal)
        return BigDecimal('0') if @total_weight <= FREE_SHIPPING_WEIGHT
        
        BASE_CHARGE + (@total_weight * RATE_PER_KG)
      end

      def description
        "Weight-based: #{@total_weight}kg"
      end
    end
  end
end
```

**Usage**:
```ruby
delivery = Acme::Strategies::WeightBasedDelivery.new

# Add item weights
delivery.add_item_weight(2.5)  # 2.5kg
delivery.add_item_weight(1.0)  # 1.0kg

delivery.calculate(100)  # => 9.20 ($3.95 + 3.5kg × $1.50)
```

---

### Example 4: User Tier Based Delivery

```ruby
# frozen_string_literal: true

module Acme
  module Strategies
    class UserTierDelivery < DeliveryStrategy
      TIER_DISCOUNTS = {
        premium: BigDecimal('1.0'),    # 100% off (free)
        gold: BigDecimal('0.5'),       # 50% off
        silver: BigDecimal('0.25'),    # 25% off
        standard: BigDecimal('0')      # No discount
      }.freeze

      def initialize(base_delivery_strategy, user_tier: :standard)
        @base_strategy = base_delivery_strategy
        @user_tier = user_tier.to_sym
        validate_tier!
      end

      def calculate(subtotal)
        base_charge = @base_strategy.calculate(subtotal)
        discount_rate = TIER_DISCOUNTS[@user_tier]
        
        base_charge * (BigDecimal('1') - discount_rate)
      end

      def description
        "User tier: #{@user_tier} (#{(TIER_DISCOUNTS[@user_tier] * 100).to_i}% off)"
      end

      private

      def validate_tier!
        unless TIER_DISCOUNTS.key?(@user_tier)
          raise ArgumentError, "Invalid tier: #{@user_tier}"
        end
      end
    end
  end
end
```

**Usage**:
```ruby
base = Acme::Strategies::TieredDeliveryCharge.new(standard_rules)

# Premium user (free delivery)
premium_delivery = Acme::Strategies::UserTierDelivery.new(base, user_tier: :premium)
premium_delivery.calculate(30)  # => 0 (100% discount)

# Gold user (50% off)
gold_delivery = Acme::Strategies::UserTierDelivery.new(base, user_tier: :gold)
gold_delivery.calculate(30)  # => 2.475 ($4.95 × 0.5)

# Standard user (no discount)
standard_delivery = Acme::Strategies::UserTierDelivery.new(base, user_tier: :standard)
standard_delivery.calculate(30)  # => 4.95 (no discount)
```

---

## Usage Examples

### Standard Setup

```ruby
require_relative 'lib/acme'

# Create standard delivery
delivery = Acme::BasketFactory.standard_delivery

# Use in basket
basket = Acme::Basket.new(
  catalogue: catalogue,
  delivery_strategy: delivery,
  offer_strategies: offers
)
```

### Custom Configuration

```ruby
# Complex delivery rules
rules = [
  { threshold: 200, charge: 0 },      # Free over $200
  { threshold: 100, charge: 5.00 },   # $5 for $100-$199
  { threshold: 50, charge: 7.50 },    # $7.50 for $50-$99
  { threshold: 0, charge: 9.95 }      # $9.95 under $50
]

delivery = Acme::Strategies::TieredDeliveryCharge.new(rules)
```

### Combining Strategies (Decorator Pattern)

```ruby
# Base tiered delivery
base = Acme::Strategies::TieredDeliveryCharge.new(standard_rules)

# Add peak hours surcharge
with_peak = Acme::Strategies::PeakHoursSurcharge.new(base)

# Add user tier discount
final_delivery = Acme::Strategies::UserTierDelivery.new(with_peak, user_tier: :gold)

# Use in basket
basket = Acme::Basket.new(
  catalogue: catalogue,
  delivery_strategy: final_delivery,
  offer_strategies: offers
)
```

---

## Testing Strategies

### Basic Strategy Test

```ruby
# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Acme::Strategies::TieredDeliveryCharge do
  let(:rules) do
    [
      { threshold: 90, charge: 0 },
      { threshold: 50, charge: 2.95 },
      { threshold: 0, charge: 4.95 }
    ]
  end

  subject(:strategy) { described_class.new(rules) }

  describe '#calculate' do
    it 'returns free delivery for orders >= $90' do
      expect(strategy.calculate(90)).to eq(BigDecimal('0'))
      expect(strategy.calculate(100)).to eq(BigDecimal('0'))
    end

    it 'returns $2.95 for orders $50-$89.99' do
      expect(strategy.calculate(50)).to eq(BigDecimal('2.95'))
      expect(strategy.calculate(75)).to eq(BigDecimal('2.95'))
      expect(strategy.calculate(89.99)).to eq(BigDecimal('2.95'))
    end

    it 'returns $4.95 for orders < $50' do
      expect(strategy.calculate(0)).to eq(BigDecimal('4.95'))
      expect(strategy.calculate(25)).to eq(BigDecimal('4.95'))
      expect(strategy.calculate(49.99)).to eq(BigDecimal('4.95'))
    end

    it 'handles boundary conditions correctly' do
      expect(strategy.calculate(49.99)).to eq(BigDecimal('4.95'))
      expect(strategy.calculate(50.00)).to eq(BigDecimal('2.95'))
      expect(strategy.calculate(89.99)).to eq(BigDecimal('2.95'))
      expect(strategy.calculate(90.00)).to eq(BigDecimal('0'))
    end
  end

  describe 'validation' do
    it 'raises error for non-array rules' do
      expect {
        described_class.new('not an array')
      }.to raise_error(ArgumentError, /must be an array/)
    end

    it 'raises error for empty rules' do
      expect {
        described_class.new([])
      }.to raise_error(ArgumentError, /cannot be empty/)
    end

    it 'raises error for negative threshold' do
      bad_rules = [{ threshold: -10, charge: 5 }]
      expect {
        described_class.new(bad_rules)
      }.to raise_error(ArgumentError, /must be non-negative/)
    end
  end
end
```

### Custom Strategy Test

```ruby
RSpec.describe Acme::Strategies::DistanceBasedDelivery do
  describe '#calculate' do
    it 'calculates delivery based on distance' do
      delivery = described_class.new(10)  # 10 miles
      
      # $2.95 base + (10 miles × $0.50) = $7.95
      expect(delivery.calculate(50)).to eq(BigDecimal('7.95'))
    end

    it 'validates positive distance' do
      expect {
        described_class.new(-5)
      }.to raise_error(ArgumentError, /must be positive/)
    end
  end
end
```

---

## Best Practices

### 1. Always Return BigDecimal

```ruby
# Good
def calculate(subtotal)
  BigDecimal('5.99')
end

# Bad - returns Float
def calculate(subtotal)
  5.99
end
```

### 2. Validate Inputs

```ruby
def initialize(rate)
  raise ArgumentError, 'Rate must be non-negative' if rate.negative?
  raise ArgumentError, 'Rate cannot be nil' if rate.nil?
  
  @rate = rate.to_d
end
```

### 3. Handle Edge Cases

```ruby
def calculate(subtotal)
  # Handle nil or invalid subtotal
  return BigDecimal('0') if subtotal.nil? || subtotal.negative?
  
  # Your calculation logic
end
```

### 4. Provide Description Method

```ruby
def description
  "Tiered delivery: #{@rules.length} tiers"
end
```

### 5. Make Strategies Immutable

```ruby
def rules
  @rules.dup  # Return copy, not original
end
```

### 6. Use Constants for Magic Numbers

```ruby
class MyDelivery < DeliveryStrategy
  BASE_CHARGE = BigDecimal('2.95')
  RATE_PER_UNIT = BigDecimal('0.50')
  FREE_THRESHOLD = BigDecimal('100')
  
  def calculate(subtotal)
    return BigDecimal('0') if subtotal >= FREE_THRESHOLD
    BASE_CHARGE + (units * RATE_PER_UNIT)
  end
end
```

### 7. Document Public Methods

```ruby
# Calculate delivery charge
#
# @param subtotal [BigDecimal] order subtotal after discounts
# @return [BigDecimal] delivery charge amount
# @example
#   delivery.calculate(BigDecimal('50.00'))  # => BigDecimal('4.95')
def calculate(subtotal)
  # Implementation
end
```

---

## Strategy Selection Guide

| Scenario | Recommended Strategy |
|----------|---------------------|
| Simple pricing | `FlatRateDelivery` |
| Order value based | `TieredDeliveryCharge` |
| Promotions | `FreeDelivery` |
| Geographic | `DistanceBasedDelivery(For Future extension example)` |
| Item weight | `WeightBasedDelivery(For Future extension example)` |
| User benefits | `UserTierDelivery(For Future extension example)` |
| Time-sensitive | `PeakHoursSurcharge(For Future extension example)` |
| Complex rules | Combine multiple strategies |

---

## Quick Start Template

```ruby
# frozen_string_literal: true

module Acme
  module Strategies
    class MyCustomDelivery < DeliveryStrategy
      def initialize(param)
        # Validate params
        @param = param
      end

      def calculate(subtotal)
        # Your logic here
        # Must return BigDecimal
        BigDecimal('0')
      end

      def description
        "My custom delivery strategy"
      end
    end
  end
end
```

---

## Test Coverage(Local)

![alt text](image.png)

---

## Further Reading

- See `lib/acme/strategies/tiered_delivery_charge.rb` for complete implementation
- See `spec/acme/strategies/tiered_delivery_charge_spec.rb` for test examples
- See `lib/acme/strategies/advanced_strategies.rb` for more examples

---

This guide demonstrates
- Clean abstraction design
- Extensibility through inheritance
- Real-world examples
- Comprehensive testing
- Best practices and patterns

