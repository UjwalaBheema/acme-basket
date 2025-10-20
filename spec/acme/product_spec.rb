# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Acme::Product do
  describe '#initialize' do
    it 'creates a product with valid attributes' do
      product = described_class.new(code: 'R01', price: 32.95, name: 'Red Widget')

      expect(product.code).to eq('R01')
      expect(product.price).to eq(BigDecimal('32.95'))
      expect(product.name).to eq('Red Widget')
    end

    it 'strips whitespace from code and name' do
      product = described_class.new(code: '  R01  ', price: 10, name: '  Widget  ')

      expect(product.code).to eq('R01')
      expect(product.name).to eq('Widget')
    end

    it 'converts price to BigDecimal' do
      product = described_class.new(code: 'R01', price: 32.95, name: 'Red Widget')

      expect(product.price).to be_a(BigDecimal)
    end

    context 'with invalid attributes' do
      it 'raises error for blank code' do
        expect do
          described_class.new(code: '', price: 10, name: 'Widget')
        end.to raise_error(Acme::InvalidProductError, /code cannot be blank/)
      end

      it 'raises error for blank name' do
        expect do
          described_class.new(code: 'R01', price: 10, name: '')
        end.to raise_error(Acme::InvalidProductError, /name cannot be blank/)
      end

      it 'raises error for non-positive price' do
        expect do
          described_class.new(code: 'R01', price: 0, name: 'Widget')
        end.to raise_error(Acme::InvalidProductError, /price must be positive/)
      end

      it 'raises error for negative price' do
        expect do
          described_class.new(code: 'R01', price: -10, name: 'Widget')
        end.to raise_error(Acme::InvalidProductError, /price must be positive/)
      end
    end
  end

  describe '#to_s' do
    it 'returns formatted string representation' do
      product = described_class.new(code: 'R01', price: 32.95, name: 'Red Widget')

      expect(product.to_s).to eq('Red Widget (R01): $32.95')
    end
  end

  describe '#to_h' do
    it 'returns hash representation' do
      product = described_class.new(code: 'R01', price: 32.95, name: 'Red Widget')

      expect(product.to_h).to eq({
                                   code: 'R01',
                                   name: 'Red Widget',
                                   price: 32.95
                                 })
    end
  end
end
