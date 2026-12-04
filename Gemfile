# frozen_string_literal: true

source "https://rubygems.org"

gemspec

group :development do
  gem "minitest", "~> 6.0" # minitest provides a complete suite of testing facilities supporting TDD, BDD, and benchmarking
  gem "rake", "~> 13.0" # Rake is a Make-like program implemented in Ruby
end

group :lint do
  gem "rebundler", "~> 1.1", require: false # Rebundler makes your Gemfile look good.
  gem "rubocop", "~> 1.93" # Automatic Ruby code style checking tool.
  gem "rubocop-minitest", require: false # Automatic Minitest code style checking tool.
  gem "rubocop-rake", require: false # A RuboCop plugin for Rake
end

group :mutation do
  gem "mutineer", "~> 1.11", require: false # A clean-room mutation-testing tool for Ruby (Prism + stdlib only).
end
