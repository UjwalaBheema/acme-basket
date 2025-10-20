# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Acme::Strategies::BuyOneGetSecondHalfPrice do
  subject(:offer) { described_class.new('R01') }

  let(:red_widget) { Acme::Product.new(code: 'R01', price: 32.95, name: 'Red Widget') }
  let(:green_widget) { Acme::Product.new(code: 'G01', price: 24.95, name: 'Green Widget') }
  let(:blue_widget) { Acme::Product.new(code: 'B01', price: 7.95, name: 'Blue Widget') }

  describe '#initialize' do
    it 'creates offer with product code' do
      expect(offer.product_code).to eq('R01')
    end

    it 'strips whitespace from product code' do
      offer = described_class.new('  R01  ')

      expect(offer.product_code).to eq('R01')
    end

    it 'raises error for blank product code' do
      expect do
        described_class.new('')
      end.to raise_error(ArgumentError, /cannot be blank/)
    end
  end

  describe '#apply' do
    context 'with zero matching items' do
      it 'returns zero discount' do
        items = [green_widget, blue_widget]

        expect(offer.apply(items)).to eq(BigDecimal('0'))
      end
    end

    context 'with one matching item' do
      it 'returns zero discount (no pair)' do
        items = [red_widget]

        expect(offer.apply(items)).to eq(BigDecimal('0'))
      end
    end

    context 'with two matching items' do
      it 'discounts the second item by 50%' do
        items = [red_widget, red_widget]
        expected_discount = (BigDecimal('32.95') * BigDecimal('0.5')).round(2)

        expect(offer.apply(items)).to eq(expected_discount)
      end
    end

    context 'with three matching items' do
      it 'discounts only the second item (one pair)' do
        items = [red_widget, red_widget, red_widget]
        expected_discount = (BigDecimal('32.95') * BigDecimal('0.5')).round(2)

        expect(offer.apply(items)).to eq(expected_discount)
      end
    end

    context 'with four matching items' do
      it 'discounts second and fourth items (two pairs)' do
        items = [red_widget, red_widget, red_widget, red_widget]
        expected_discount = BigDecimal('32.95') * BigDecimal('0.5') * 2

        expect(offer.apply(items)).to eq(expected_discount)
      end
    end

    context 'with mixed items' do
      it 'applies discount only to matching items' do
        items = [red_widget, green_widget, red_widget, blue_widget]
        expected_discount = (BigDecimal('32.95') * BigDecimal('0.5')).round(2)

        discount = offer.apply(items)

        expect(discount).to eq(expected_discount)
      end

      it 'handles multiple different products' do
        items = [blue_widget, red_widget, green_widget, red_widget, blue_widget]
        expected_discount = (BigDecimal('32.95') * BigDecimal('0.5')).round(2)

        expect(offer.apply(items)).to eq(expected_discount)
      end
    end

    context 'with empty basket' do
      it 'returns zero discount' do
        expect(offer.apply([])).to eq(BigDecimal('0'))
      end
    end
  end

  describe '#description' do
    it 'returns human-readable offer description' do
      expect(offer.description).to eq('Buy one R01, get the second half price')
    end
  end
end
