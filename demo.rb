#!/usr/bin/env ruby
# frozen_string_literal: true

require_relative 'lib/acme'

# Helper method to run demo scenarios
def run_scenario(description, product_codes)
  puts "\n#{'=' * 60}"
  puts description
  puts '=' * 60
  puts "Items: #{product_codes.join(', ')}"
  puts

  basket = Acme::BasketFactory.create_standard_basket
  product_codes.each { |code| basket.add(code) }

  breakdown = basket.breakdown
  puts "Subtotal:            $#{format('%.2f', breakdown[:subtotal])}"
  puts "Discount:           -$#{format('%.2f', breakdown[:discount])}"
  puts '-' * 60
  puts "Discounted Subtotal: $#{format('%.2f', breakdown[:discounted_subtotal])}"
  puts "Delivery:           +$#{format('%.2f', breakdown[:delivery])}"
  puts '-' * 60
  puts "TOTAL:               $#{format('%.2f', breakdown[:total])}"
  puts
end

puts <<~BANNER

  ╔════════════════════════════════════════════════════════════╗
  ║                                                            ║
  ║              ACME WIDGET CO - BASKET DEMO                  ║
  ║                                                            ║
  ║  Demonstrating the basket system with delivery rules      ║
  ║  and the buy-one-get-second-half-price offer              ║
  ║                                                            ║
  ╚════════════════════════════════════════════════════════════╝

BANNER

puts "\n PRODUCT CATALOGUE"
puts '-' * 60
catalogue = Acme::BasketFactory.standard_catalogue
catalogue.all.each do |product|
  puts product
end

puts "\n\n DELIVERY RULES"
puts '-' * 60
puts '• Orders under $50:    $4.95'
puts '• Orders $50 - $89.99: $2.95'
puts '• Orders $90+:         FREE'

puts "\n\n ACTIVE OFFERS"
puts '-' * 60
puts '• Buy one Red Widget (R01), get the second half price'

puts "\n\n#{'=' * 60}"
puts 'EXAMPLE BASKETS FROM SPECIFICATION'
puts '=' * 60

# Example 1: B01, G01
run_scenario('Example 1: Blue Widget + Green Widget', %w[B01 G01])

# Example 2: R01, R01 (with BOGO offer)
run_scenario('Example 2: Two Red Widgets (BOGO applies!)', %w[R01 R01])

# Example 3: R01, G01
run_scenario('Example 3: Red Widget + Green Widget', %w[R01 G01])

# Example 4: Complex basket
run_scenario(
  'Example 4: Complex Basket (2 Blue, 3 Red - BOGO applies!)',
  %w[B01 B01 R01 R01 R01]
)

puts "\n#{'=' * 60}"
puts 'ADDITIONAL SCENARIOS'
puts '=' * 60

# Additional: Empty basket
run_scenario('Empty Basket', [])

# Additional: Free delivery threshold
run_scenario('Free Delivery Threshold (4 Red Widgets)', %w[R01 R01 R01 R01])

# Additional: Just under $50
run_scenario('Just Under $50 Threshold', %w[G01 B01 B01])

puts "\n All scenarios completed successfully!\n\n"
