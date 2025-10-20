# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'Basket Integration Tests' do
  describe 'Complete shopping workflows' do
    let(:basket) { Acme::BasketFactory.create_standard_basket }

    context 'basic shopping journey' do
      it 'allows adding items progressively and calculating total' do
        # Customer starts shopping
        expect(basket.empty?).to be true

        # Adds first item
        basket.add('R01')
        expect(basket.items_count).to eq(1)

        # Sees they want more
        basket.add('G01')
        basket.add('B01')
        expect(basket.items_count).to eq(3)

        # Checks total
        total = basket.total
        expect(total).to be_a(BigDecimal)
        expect(total).to be > 0

        # Gets detailed breakdown
        breakdown = basket.breakdown
        expect(breakdown[:items_count]).to eq(3)
        expect(breakdown[:total]).to eq(total)
      end

      it 'allows removing all items and starting over' do
        basket.add('R01').add('G01').add('B01')
        expect(basket.items_count).to eq(3)

        basket.clear
        expect(basket.empty?).to be true
        expect(basket.total).to eq(BigDecimal('4.95')) # Minimum delivery
      end
    end

    context 'offer awareness journey' do
      it 'customer discovers BOGO offer by adding second item' do
        # Add first red widget
        basket.add('R01')
        first_total = basket.total
        expect(first_total).to eq(BigDecimal('37.90')) # 32.95 + 4.95 delivery

        # Add second red widget - BOGO kicks in!
        basket.add('R01')
        second_total = basket.total

        # Customer saves money!
        discount = basket.breakdown[:discount]
        expect(discount).to eq(BigDecimal('16.48')) # 50% of 32.95
        expect(second_total).to eq(BigDecimal('54.37'))
      end

      it 'customer experiments with different quantities' do
        # Try 3 items
        basket.add('R01').add('R01').add('R01')
        three_items = basket.breakdown

        expect(three_items[:discount]).to eq(BigDecimal('16.48')) # Only 1 pair

        # Clear and try 4 items
        basket.clear
        basket.add('R01').add('R01').add('R01').add('R01')
        four_items = basket.breakdown

        expect(four_items[:discount]).to eq(BigDecimal('32.95')) # 2 pairs
      end
    end

    context 'delivery threshold optimization' do
      it 'customer tries to reach free delivery threshold' do
        # Initial basket
        basket.add('B01').add('B01') # $15.90 subtotal
        initial = basket.breakdown
        expect(initial[:delivery]).to eq(BigDecimal('4.95'))

        # Add more to reach $50 threshold
        basket.add('G01').add('G01') # Now $65.80 subtotal
        mid = basket.breakdown
        expect(mid[:delivery]).to eq(BigDecimal('2.95')) # Cheaper delivery!

        # Add more to reach free delivery
        basket.add('R01') # Now $98.75 subtotal
        final = basket.breakdown
        expect(final[:delivery]).to eq(BigDecimal('0')) # Free!
      end

      it 'shows delivery savings in breakdown' do
        basket.add('R01').add('R01').add('R01')
        breakdown = basket.breakdown

        # After BOGO discount, subtotal is $82.375
        # This is between $50-90, so $2.95 delivery
        expect(breakdown[:delivery]).to eq(BigDecimal('2.95'))

        # If one more item added, would get free delivery
        basket.add('R01')
        new_breakdown = basket.breakdown
        expect(new_breakdown[:delivery]).to eq(BigDecimal('0'))
      end
    end

    context 'edge cases and error handling' do
      it 'handles invalid product codes gracefully' do
        basket.add('R01')

        expect do
          basket.add('INVALID')
        end.to raise_error(Acme::ProductNotFoundError) do |error|
          expect(error.product_code).to eq('INVALID')
        end

        # Basket state unchanged after error
        expect(basket.items_count).to eq(1)
      end

      it 'handles empty basket total calculation' do
        expect(basket.empty?).to be true
        expect(basket.total).to eq(BigDecimal('4.95')) # Minimum delivery
        expect(basket.breakdown[:subtotal]).to eq(BigDecimal('0'))
      end

      it 'handles whitespace in product codes' do
        expect { basket.add('  R01  ') }.not_to raise_error
        expect(basket.items_count).to eq(1)
      end
    end

    context 'calculation consistency' do
      it 'produces same total regardless of add order' do
        basket1 = Acme::BasketFactory.create_standard_basket
        basket1.add('R01').add('G01').add('B01')

        basket2 = Acme::BasketFactory.create_standard_basket
        basket2.add('B01').add('R01').add('G01')

        basket3 = Acme::BasketFactory.create_standard_basket
        basket3.add('G01').add('B01').add('R01')

        expect(basket1.total).to eq(basket2.total)
        expect(basket2.total).to eq(basket3.total)
      end

      it 'maintains precision across multiple calculations' do
        basket.add('R01').add('R01')

        # Calculate total multiple times
        totals = 100.times.map { basket.total }

        # All calculations should be identical
        expect(totals.uniq.length).to eq(1)
        expect(totals.first).to eq(BigDecimal('54.37'))
      end
    end

    context 'method chaining' do
      it 'supports fluent interface for basket operations' do
        result = basket
          .add('R01')
          .add('G01')
          .add('B01')

        expect(result).to eq(basket)
        expect(basket.items_count).to eq(3)

        basket.clear.add('R01')
        expect(basket.items_count).to eq(1)
      end
    end
  end

  describe 'Custom configuration workflows' do
    it 'creates basket with different delivery rules' do
      products = [
        Acme::Product.new(code: 'P1', price: 10, name: 'Product 1')
      ]
      delivery_rules = [{ threshold: 0, charge: 0 }] # Always free

      basket = Acme::BasketFactory.create_basket(
        products: products,
        delivery_rules: delivery_rules,
        offers: []
      )

      basket.add('P1')
      expect(basket.total).to eq(BigDecimal('10'))
    end

    it 'creates basket with no offers' do
      basket = Acme::Basket.new(
        catalogue: Acme::BasketFactory.standard_catalogue,
        delivery_strategy: Acme::BasketFactory.standard_delivery,
        offer_strategies: []
      )

      basket.add('R01').add('R01')
      breakdown = basket.breakdown

      expect(breakdown[:discount]).to eq(BigDecimal('0'))
      expect(breakdown[:total]).to eq(BigDecimal('68.85')) # No BOGO discount
    end
  end

  describe 'Real-world scenarios from specification' do
    let(:basket) { Acme::BasketFactory.create_standard_basket }

    # These are the exact test cases from the assignment
    it 'Scenario 1: B01, G01 = $37.85' do
      basket.add('B01').add('G01')
      expect(basket.total).to eq(BigDecimal('37.85'))
    end

    it 'Scenario 2: R01, R01 = $54.37 (with BOGO)' do
      basket.add('R01').add('R01')
      expect(basket.total).to eq(BigDecimal('54.37'))
    end

    it 'Scenario 3: R01, G01 = $60.85' do
      basket.add('R01').add('G01')
      expect(basket.total).to eq(BigDecimal('60.85'))
    end

    it 'Scenario 4: B01, B01, R01, R01, R01 = $98.27' do
      basket.add('B01').add('B01').add('R01').add('R01').add('R01')
      expect(basket.total).to eq(BigDecimal('98.27'))
    end
  end
end
