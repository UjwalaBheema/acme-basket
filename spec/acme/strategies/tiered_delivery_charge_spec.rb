# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Acme::Strategies::TieredDeliveryCharge do
  subject(:strategy) { described_class.new(rules) }

  let(:rules) do
    [
      { threshold: 90, charge: 0 },
      { threshold: 50, charge: 2.95 },
      { threshold: 0, charge: 4.95 }
    ]
  end

  describe '#initialize' do
    it 'creates strategy with valid rules' do
      expect(strategy).to be_a(described_class)
    end

    it 'sorts rules by threshold descending' do
      sorted_rules = strategy.rules
      thresholds = sorted_rules.map { |r| r[:threshold] }

      expect(thresholds).to eq([90, 50, 0].map { |t| BigDecimal(t) })
    end

    context 'with invalid rules' do
      it 'raises error for non-array' do
        expect do
          described_class.new('not an array')
        end.to raise_error(ArgumentError, /must be an array/)
      end

      it 'raises error for empty array' do
        expect do
          described_class.new([])
        end.to raise_error(ArgumentError, /cannot be empty/)
      end

      it 'raises error for missing threshold key' do
        expect do
          described_class.new([{ charge: 5 }])
        end.to raise_error(ArgumentError, /must have :threshold and :charge/)
      end

      it 'raises error for missing charge key' do
        expect do
          described_class.new([{ threshold: 50 }])
        end.to raise_error(ArgumentError, /must have :threshold and :charge/)
      end

      it 'raises error for negative threshold' do
        expect do
          described_class.new([{ threshold: -10, charge: 5 }])
        end.to raise_error(ArgumentError, /Threshold must be non-negative/)
      end

      it 'raises error for negative charge' do
        expect do
          described_class.new([{ threshold: 50, charge: -5 }])
        end.to raise_error(ArgumentError, /Charge must be non-negative/)
      end
    end
  end

  describe '#calculate' do
    it 'returns free delivery for orders >= $90' do
      expect(strategy.calculate(90)).to eq(BigDecimal('0'))
      expect(strategy.calculate(100)).to eq(BigDecimal('0'))
      expect(strategy.calculate(150)).to eq(BigDecimal('0'))
    end

    it 'returns $2.95 for orders >= $50 and < $90' do
      expect(strategy.calculate(50)).to eq(BigDecimal('2.95'))
      expect(strategy.calculate(75)).to eq(BigDecimal('2.95'))
      expect(strategy.calculate(89.99)).to eq(BigDecimal('2.95'))
    end

    it 'returns $4.95 for orders < $50' do
      expect(strategy.calculate(0)).to eq(BigDecimal('4.95'))
      expect(strategy.calculate(25)).to eq(BigDecimal('4.95'))
      expect(strategy.calculate(49.99)).to eq(BigDecimal('4.95'))
    end

    it 'handles threshold boundaries correctly' do
      expect(strategy.calculate(89.99)).to eq(BigDecimal('2.95'))
      expect(strategy.calculate(90.00)).to eq(BigDecimal('0'))
      expect(strategy.calculate(49.99)).to eq(BigDecimal('4.95'))
      expect(strategy.calculate(50.00)).to eq(BigDecimal('2.95'))
    end

    it 'converts numeric input to BigDecimal' do
      result = strategy.calculate(100.50)

      expect(result).to be_a(BigDecimal)
    end
  end

  describe '#rules' do
    it 'returns copy of rules array' do
      rules_copy = strategy.rules

      expect(rules_copy).to be_a(Array)
      expect(rules_copy).not_to be(strategy.rules) # Different object
    end
  end
end
