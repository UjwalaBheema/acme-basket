# frozen_string_literal: true

require 'spec_helper'
require 'acme/strategies/advanced_strategies'

RSpec.describe 'Advanced Strategies' do
  let(:red_widget) { Acme::Product.new(code: 'R01', price: 32.95, name: 'Red Widget') }
  let(:green_widget) { Acme::Product.new(code: 'G01', price: 24.95, name: 'Green Widget') }
  let(:blue_widget) { Acme::Product.new(code: 'B01', price: 7.95, name: 'Blue Widget') }

  describe Acme::Strategies::PercentageDiscount do
    describe '#apply' do
      context 'with no product filter' do
        subject(:offer) { described_class.new(0.10) }

        it 'applies discount to all items' do
          items = [red_widget, green_widget, blue_widget]
          expected = ((32.95 + 24.95 + 7.95) * 0.10).round(2)

          expect(offer.apply(items)).to eq(BigDecimal(expected.to_s))
        end
      end

      context 'with product filter' do
        subject(:offer) { described_class.new(0.20, product_codes: %w[R01 G01]) }

        it 'applies discount only to specified products' do
          items = [red_widget, green_widget, blue_widget]
          expected = ((32.95 + 24.95) * 0.20).round(2)

          expect(offer.apply(items)).to eq(BigDecimal(expected.to_s))
        end
      end

      it 'validates percentage range' do
        expect { described_class.new(-0.1) }.to raise_error(ArgumentError)
        expect { described_class.new(1.5) }.to raise_error(ArgumentError)
      end
    end

    describe '#description' do
      it 'describes discount for all products' do
        offer = described_class.new(0.15)
        expect(offer.description).to eq('15% off all products')
      end

      it 'describes discount for specific products' do
        offer = described_class.new(0.10, product_codes: ['R01'])
        expect(offer.description).to eq('10% off R01')
      end
    end
  end

  describe Acme::Strategies::BuyXGetYFree do
    describe '#apply' do
      subject(:offer) { described_class.new('B01', buy: 2, get: 1) }

      it 'gives no discount with insufficient items' do
        items = [blue_widget, blue_widget]
        expect(offer.apply(items)).to eq(BigDecimal('0'))
      end

      it 'gives 1 free with 3 items' do
        items = [blue_widget, blue_widget, blue_widget]
        expected = BigDecimal('7.95')

        expect(offer.apply(items)).to eq(expected)
      end

      it 'gives 2 free with 6 items' do
        items = Array.new(6, blue_widget)
        expected = BigDecimal('7.95') * 2

        expect(offer.apply(items)).to eq(expected)
      end

      it 'handles mixed items correctly' do
        items = [blue_widget, red_widget, blue_widget, blue_widget, green_widget]
        expected = BigDecimal('7.95')

        expect(offer.apply(items)).to eq(expected)
      end
    end
  end

  describe Acme::Strategies::BundleDiscount do
    describe '#apply' do
      subject(:offer) { described_class.new(%w[R01 G01], 5.00) }

      it 'gives no discount without complete bundle' do
        items = [red_widget]
        expect(offer.apply(items)).to eq(BigDecimal('0'))
      end

      it 'gives discount for one complete bundle' do
        items = [red_widget, green_widget]
        expect(offer.apply(items)).to eq(BigDecimal('5.00'))
      end

      it 'gives discount for two complete bundles' do
        items = [red_widget, green_widget, red_widget, green_widget]
        expect(offer.apply(items)).to eq(BigDecimal('10.00'))
      end

      it 'handles incomplete second bundle' do
        items = [red_widget, green_widget, red_widget]
        expect(offer.apply(items)).to eq(BigDecimal('5.00'))
      end

      it 'validates bundle size' do
        expect do
          described_class.new(['R01'], 5.00)
        end.to raise_error(ArgumentError, /at least 2 products/)
      end
    end
  end

  describe Acme::Strategies::QuantityDiscount do
    subject(:offer) { described_class.new('B01', tiers) }

    let(:tiers) do
      [
        { min_quantity: 10, discount_per_item: 0.50 },
        { min_quantity: 5, discount_per_item: 0.25 }
      ]
    end

    it 'gives no discount below minimum quantity' do
      items = Array.new(4, blue_widget)
      expect(offer.apply(items)).to eq(BigDecimal('0'))
    end

    it 'applies first tier discount' do
      items = Array.new(7, blue_widget)
      expected = 7 * BigDecimal('0.25')

      expect(offer.apply(items)).to eq(expected)
    end

    it 'applies second tier discount' do
      items = Array.new(12, blue_widget)
      expected = 12 * BigDecimal('0.50')

      expect(offer.apply(items)).to eq(expected)
    end
  end

  describe Acme::Strategies::MinimumSpendDiscount do
    subject(:offer) { described_class.new(100, 10) }

    it 'gives no discount below minimum spend' do
      items = [blue_widget]
      expect(offer.apply(items)).to eq(BigDecimal('0'))
    end

    it 'gives discount when minimum spend reached' do
      items = [red_widget, red_widget, red_widget, red_widget]
      expect(offer.apply(items)).to eq(BigDecimal('10'))
    end
  end

  describe Acme::Strategies::FreeDelivery do
    subject(:strategy) { described_class.new }

    it 'always returns zero' do
      expect(strategy.calculate(0)).to eq(BigDecimal('0'))
      expect(strategy.calculate(100)).to eq(BigDecimal('0'))
      expect(strategy.calculate(1000)).to eq(BigDecimal('0'))
    end
  end

  describe Acme::Strategies::FlatRateDelivery do
    subject(:strategy) { described_class.new(5.99) }

    it 'returns fixed rate regardless of subtotal' do
      expect(strategy.calculate(10)).to eq(BigDecimal('5.99'))
      expect(strategy.calculate(100)).to eq(BigDecimal('5.99'))
      expect(strategy.calculate(1000)).to eq(BigDecimal('5.99'))
    end

    it 'validates rate is non-negative' do
      expect { described_class.new(-5) }.to raise_error(ArgumentError)
    end
  end
end
