# frozen_string_literal: true

require "rubygems/credential_store"
require_relative "../one_password/backend"

Gem::CredentialStore.register_backend("1password", Gem::CredentialStore::OnePasswordBackend.new)
