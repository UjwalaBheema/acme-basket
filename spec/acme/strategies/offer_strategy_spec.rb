# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Acme::Strategies::OfferStrategy do
  describe '#apply' do
    it 'raises NotImplementedError when not overridden' do
      strategy = described_class.new

      expect do
        strategy.apply([])
      end.to raise_error(NotImplementedError, /must implement #apply/)
    end
  end

  describe '#description' do
    it 'returns class name by default' do
      strategy = described_class.new

      expect(strategy.description).to eq('Acme::Strategies::OfferStrategy')
    end
  end
end
