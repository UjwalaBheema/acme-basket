# frozen_string_literal: true

require 'bigdecimal'
require 'bigdecimal/util'
require 'pry'

require_relative 'acme/version'
require_relative 'acme/errors'
require_relative 'acme/product'
require_relative 'acme/product_catalogue'
require_relative 'acme/strategies/delivery_strategy'
require_relative 'acme/strategies/tiered_delivery_charge'
require_relative 'acme/strategies/offer_strategy'
require_relative 'acme/strategies/buy_one_get_second_half_price'
require_relative 'acme/basket'
require_relative 'acme/basket_factory'

# Main namespace for Acme Widget Co
module Acme
end
