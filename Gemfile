# frozen_string_literal: true

source "https://rubygems.org"

gemspec

group :development do
  gem "minitest", "~> 6.0"
  gem "rake", "~> 13.0"
end

group :lint do
  gem "rubocop", "~> 1.93"
  gem "rubocop-minitest", require: false
  gem "rubocop-rake", require: false
end

group :mutation do
  gem "mutineer", "~> 1.11", require: false
end
