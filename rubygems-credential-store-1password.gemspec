# frozen_string_literal: true

require_relative "lib/rubygems/credential_store/one_password/version"

Gem::Specification.new do |spec|
  spec.name = "rubygems-credential-store-1password"
  spec.version = Gem::CredentialStore::OnePasswordBackend::VERSION
  spec.authors = ["Dennis Paagman"]

  spec.summary = "1Password backend for the RubyGems credential store"
  spec.description = "Keeps RubyGems and Bundler credentials in 1Password, via the 1Password CLI, " \
                     "when credential_store is set to 1password."
  spec.homepage = "https://github.com/dennispaagman/rubygems-credential-store-1password"
  spec.license = "MIT"

  spec.required_ruby_version = ">= 3.2"
  spec.required_rubygems_version = ">= 4.1.0"

  spec.metadata = {
    "changelog_uri" => "#{spec.homepage}/blob/main/CHANGELOG.md",
    "bug_tracker_uri" => "#{spec.homepage}/issues",
    "rubygems_mfa_required" => "true",
  }

  spec.files = Dir["lib/**/*.rb", "README.md", "MIGRATING.md", "CHANGELOG.md", "LICENSE.txt"]
  spec.require_paths = ["lib"]
end
