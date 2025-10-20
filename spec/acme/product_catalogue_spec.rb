# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Acme::ProductCatalogue do
  subject(:catalogue) { described_class.new(products) }

  let(:red_widget) { Acme::Product.new(code: 'R01', price: 32.95, name: 'Red Widget') }
  let(:green_widget) { Acme::Product.new(code: 'G01', price: 24.95, name: 'Green Widget') }
  let(:blue_widget) { Acme::Product.new(code: 'B01', price: 7.95, name: 'Blue Widget') }
  let(:products) { [red_widget, green_widget, blue_widget] }

  describe '#initialize' do
    it 'creates catalogue with products' do
      expect(catalogue).to be_a(described_class)
    end

    it 'raises error if non-product items are provided' do
      expect do
        described_class.new([red_widget, 'not a product'])
      end.to raise_error(Acme::InvalidProductError, /must be Product instances/)
    end
  end

  describe '#find' do
    it 'finds product by code' do
      product = catalogue.find('R01')

      expect(product).to eq(red_widget)
      expect(product.name).to eq('Red Widget')
    end

    it 'finds product with whitespace in code' do
      product = catalogue.find('  R01  ')

      expect(product).to eq(red_widget)
    end

    it 'raises error for non-existent product' do
      #   expected_output = expect{ catalogue.find('INVALID') }
      expect { catalogue.find('INVALID') }.to raise_error(Acme::ProductNotFoundError) do |error|
        expect(error.product_code).to eq('INVALID')
        expect(error.message).to include('INVALID')
      end
    end
  end

  describe '#exists?' do
    it 'returns true for existing product' do
      expect(catalogue.exists?('R01')).to be true
    end

    it 'returns false for non-existent product' do
      expect(catalogue.exists?('INVALID')).to be false
    end

    it 'handles whitespace in code' do
      expect(catalogue.exists?('  R01  ')).to be true
    end
  end

  describe '#all' do
    it 'returns all products' do
      all_products = catalogue.all

      expect(all_products).to contain_exactly(red_widget, green_widget, blue_widget)
    end
  end

  describe '#count' do
    it 'returns number of products' do
      expect(catalogue.count).to eq(3)
    end
  end

  describe '#codes' do
    it 'returns all product codes' do
      expect(catalogue.codes).to contain_exactly('R01', 'G01', 'B01')
    end
  end
end
