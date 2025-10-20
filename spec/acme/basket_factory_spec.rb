# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Acme::BasketFactory do
  describe '.create_standard_basket' do
    it 'creates basket with standard configuration' do
      basket = described_class.create_standard_basket

      expect(basket).to be_a(Acme::Basket)
    end

    it 'basket can add standard products' do
      basket = described_class.create_standard_basket

      expect { basket.add('R01') }.not_to raise_error
      expect { basket.add('G01') }.not_to raise_error
      expect { basket.add('B01') }.not_to raise_error
    end

    it 'basket calculates correct totals' do
      basket = described_class.create_standard_basket
      basket.add('R01').add('R01')

      expect(basket.total).to eq(BigDecimal('54.37'))
    end
  end

  describe '.standard_catalogue' do
    subject(:catalogue) { described_class.standard_catalogue }

    it 'returns ProductCatalogue' do
      expect(catalogue).to be_a(Acme::ProductCatalogue)
    end

    it 'contains all standard products' do
      expect(catalogue.exists?('R01')).to be true
      expect(catalogue.exists?('G01')).to be true
      expect(catalogue.exists?('B01')).to be true
    end

    it 'has correct product prices' do
      expect(catalogue.find('R01').price).to eq(BigDecimal('32.95'))
      expect(catalogue.find('G01').price).to eq(BigDecimal('24.95'))
      expect(catalogue.find('B01').price).to eq(BigDecimal('7.95'))
    end
  end

  describe '.standard_delivery' do
    subject(:delivery) { described_class.standard_delivery }

    it 'returns TieredDeliveryCharge' do
      expect(delivery).to be_a(Acme::Strategies::TieredDeliveryCharge)
    end

    it 'has correct delivery thresholds' do
      expect(delivery.calculate(100)).to eq(BigDecimal('0'))
      expect(delivery.calculate(60)).to eq(BigDecimal('2.95'))
      expect(delivery.calculate(30)).to eq(BigDecimal('4.95'))
    end
  end

  describe '.standard_offers' do
    subject(:offers) { described_class.standard_offers }

    it 'returns array of offers' do
      expect(offers).to be_an(Array)
      expect(offers).not_to be_empty
    end

    it 'includes BOGO offer for R01' do
      offer = offers.first

      expect(offer).to be_a(Acme::Strategies::BuyOneGetSecondHalfPrice)
      expect(offer.product_code).to eq('R01')
    end
  end

  describe '.create_basket' do
    let(:custom_product) { Acme::Product.new(code: 'C01', price: 10, name: 'Custom') }
    let(:custom_rules) { [{ threshold: 0, charge: 5 }] }

    it 'creates basket with custom configuration' do
      basket = described_class.create_basket(
        products: [custom_product],
        delivery_rules: custom_rules,
        offers: []
      )

      expect(basket).to be_a(Acme::Basket)
      basket.add('C01')
      expect(basket.total).to eq(BigDecimal('15')) # 10 + 5 delivery
    end
  end
end
