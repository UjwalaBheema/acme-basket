# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Acme::Strategies::DeliveryStrategy do
  describe '#calculate' do
    it 'raises NotImplementedError when not overridden' do
      strategy = described_class.new

      expect do
        strategy.calculate(100)
      end.to raise_error(NotImplementedError, /must implement #calculate/)
    end
  end
end
