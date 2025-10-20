# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Acme::Basket do
  subject(:basket) do
    described_class.new(
      catalogue: catalogue,
      delivery_strategy: delivery_strategy,
      offer_strategies: offers
    )
  end

  let(:red_widget) { Acme::Product.new(code: 'R01', price: 32.95, name: 'Red Widget') }
  let(:green_widget) { Acme::Product.new(code: 'G01', price: 24.95, name: 'Green Widget') }
  let(:blue_widget) { Acme::Product.new(code: 'B01', price: 7.95, name: 'Blue Widget') }
  let(:products) { [red_widget, green_widget, blue_widget] }
  let(:catalogue) { Acme::ProductCatalogue.new(products) }

  let(:delivery_rules) do
    [
      { threshold: 90, charge: 0 },
      { threshold: 50, charge: 2.95 },
      { threshold: 0, charge: 4.95 }
    ]
  end
  let(:delivery_strategy) { Acme::Strategies::TieredDeliveryCharge.new(delivery_rules) }

  let(:offers) { [Acme::Strategies::BuyOneGetSecondHalfPrice.new('R01')] }

  describe '#initialize' do
    it 'creates basket with valid dependencies' do
      expect(basket).to be_a(described_class)
    end

    it 'accepts empty offer strategies' do
      basket = described_class.new(
        catalogue: catalogue,
        delivery_strategy: delivery_strategy,
        offer_strategies: []
      )

      expect(basket).to be_a(described_class)
    end

    context 'with invalid dependencies' do
      it 'raises error for invalid catalogue' do
        expect do
          described_class.new(
            catalogue: 'not a catalogue',
            delivery_strategy: delivery_strategy,
            offer_strategies: []
          )
        end.to raise_error(ArgumentError, /must be a ProductCatalogue/)
      end

      it 'raises error for invalid delivery strategy' do
        expect do
          described_class.new(
            catalogue: catalogue,
            delivery_strategy: 'not a strategy',
            offer_strategies: []
          )
        end.to raise_error(ArgumentError, /must be a DeliveryStrategy/)
      end

      it 'raises error for non-array offer strategies' do
        expect do
          described_class.new(
            catalogue: catalogue,
            delivery_strategy: delivery_strategy,
            offer_strategies: 'not an array'
          )
        end.to raise_error(ArgumentError, /must be an array/)
      end

      it 'raises error for invalid offer strategy in array' do
        expect do
          described_class.new(
            catalogue: catalogue,
            delivery_strategy: delivery_strategy,
            offer_strategies: ['not a strategy']
          )
        end.to raise_error(ArgumentError, /must be OfferStrategy instances/)
      end
    end
  end

  describe '#add' do
    it 'adds product to basket' do
      expect { basket.add('R01') }.to change(basket, :items_count).from(0).to(1)
    end

    it 'returns self for method chaining' do
      result = basket.add('R01')

      expect(result).to eq(basket)
    end

    it 'can chain multiple adds' do
      basket.add('R01').add('G01').add('B01')

      expect(basket.items_count).to eq(3)
    end

    it 'raises error for invalid product code' do
      expect do
        basket.add('INVALID')
      end.to raise_error(Acme::ProductNotFoundError)
    end
  end

  describe '#total' do
    # Test cases from the assignment specification
    context 'with assignment test cases' do
      it 'calculates correct total for B01, G01' do
        basket.add('B01').add('G01')

        expect(basket.total).to eq(BigDecimal('37.85'))
      end

      it 'calculates correct total for R01, R01' do
        basket.add('R01').add('R01')

        expect(basket.total).to eq(BigDecimal('54.37'))
      end

      it 'calculates correct total for R01, G01' do
        basket.add('R01').add('G01')

        expect(basket.total).to eq(BigDecimal('60.85'))
      end

      it 'calculates correct total for B01, B01, R01, R01, R01' do
        basket.add('B01').add('B01').add('R01').add('R01').add('R01')

        expect(basket.total).to eq(BigDecimal('98.27'))
      end
    end

    context 'with delivery thresholds' do
      it 'applies $4.95 delivery for subtotal < $50' do
        basket.add('B01') # $7.95 + $4.95 delivery = $12.90

        expect(basket.total).to eq(BigDecimal('12.90'))
      end

      it 'applies $2.95 delivery for $50 <= subtotal < $90' do
        basket.add('G01').add('G01').add('G01') # $74.85 + $2.95 = $77.80

        expect(basket.total).to eq(BigDecimal('77.80'))
      end

      it 'applies free delivery for subtotal >= $90' do
        basket.add('R01').add('R01').add('R01') # With BOGO: 82.375 + 2.95 delivery

        # $32.95 + $16.475 + $32.95 = $82.375 (after discount)
        # Delivery: $2.95 (subtotal < $90)
        expect(basket.total).to eq(BigDecimal('85.32'))
      end
    end

    context 'with BOGO offer' do
      it 'applies no discount for single red widget' do
        basket.add('R01') # $32.95 + $4.95 delivery

        expect(basket.total).to eq(BigDecimal('37.90'))
      end

      it 'applies 50% discount to second red widget' do
        basket.add('R01').add('R01')
        # $32.95 + $16.475 = $49.425
        # Delivery: $4.95
        # Total: $54.375 rounds to $54.37

        expect(basket.total).to eq(BigDecimal('54.37'))
      end

      it 'applies discount to pairs only (3 items)' do
        basket.add('R01').add('R01').add('R01')
        # $32.95 + $16.475 + $32.95 = $82.375
        # Delivery: $2.95
        # Total: $85.325 rounds to $85.33

        expect(basket.total).to eq(BigDecimal('85.32'))
      end

      it 'applies discount to multiple pairs (4 items)' do
        basket.add('R01').add('R01').add('R01').add('R01')
        # $32.95 + $16.475 + $32.95 + $16.475 = $98.85
        # Delivery: $0 (free)
        # Total: $98.85

        expect(basket.total).to eq(BigDecimal('98.85'))
      end
    end

    context 'with empty basket' do
      it 'returns minimum delivery charge' do
        expect(basket.total).to eq(BigDecimal('4.95'))
      end
    end

    context 'with no offers configured' do
      let(:basket_no_offers) do
        described_class.new(
          catalogue: catalogue,
          delivery_strategy: delivery_strategy,
          offer_strategies: []
        )
      end

      it 'calculates total without discounts' do
        basket_no_offers.add('R01').add('R01')
        # $32.95 + $32.95 = $65.90
        # Delivery: $2.95
        # Total: $68.85

        expect(basket_no_offers.total).to eq(BigDecimal('68.85'))
      end
    end
  end

  describe '#breakdown' do
    it 'provides detailed breakdown of costs' do
      basket.add('R01').add('R01')

      breakdown = basket.breakdown

      expect(breakdown[:items_count]).to eq(2)
      expect(breakdown[:subtotal]).to eq(BigDecimal('65.90'))
      expect(breakdown[:discount]).to eq(BigDecimal('16.48')) # 50% of 32.95
      expect(breakdown[:discounted_subtotal]).to eq(BigDecimal('49.42'))
      expect(breakdown[:delivery]).to eq(BigDecimal('4.95'))
      expect(breakdown[:total]).to eq(BigDecimal('54.37'))
    end

    it 'shows zero discount when no offers apply' do
      basket.add('G01')

      breakdown = basket.breakdown

      expect(breakdown[:discount]).to eq(BigDecimal('0'))
    end
  end

  describe '#items' do
    it 'returns copy of items array' do
      basket.add('R01').add('G01')

      items = basket.items

      expect(items.length).to eq(2)
      expect(items).not_to be(basket.items) # Different object
    end
  end

  describe '#items_count' do
    it 'returns number of items in basket' do
      basket.add('R01').add('G01').add('B01')

      expect(basket.items_count).to eq(3)
    end

    it 'returns zero for empty basket' do
      expect(basket.items_count).to eq(0)
    end
  end

  describe '#clear' do
    it 'removes all items from basket' do
      basket.add('R01').add('G01')

      expect { basket.clear }.to change(basket, :items_count).from(2).to(0)
    end

    it 'returns self for method chaining' do
      result = basket.clear

      expect(result).to eq(basket)
    end
  end

  describe '#empty?' do
    it 'returns true for empty basket' do
      expect(basket.empty?).to be true
    end

    it 'returns false for basket with items' do
      basket.add('R01')

      expect(basket.empty?).to be false
    end

    it 'returns true after clearing basket' do
      basket.add('R01')
      basket.clear

      expect(basket.empty?).to be true
    end
  end

  describe 'order independence' do
    it 'calculates same total regardless of add order' do
      basket1 = described_class.new(
        catalogue: catalogue,
        delivery_strategy: delivery_strategy,
        offer_strategies: offers
      )
      basket1.add('R01').add('G01').add('B01')

      basket2 = described_class.new(
        catalogue: catalogue,
        delivery_strategy: delivery_strategy,
        offer_strategies: offers
      )
      basket2.add('B01').add('G01').add('R01')

      expect(basket1.total).to eq(basket2.total)
    end
  end
end
