# frozen_string_literal: true

require_relative "version"
require_relative "item"
require_relative "cli"

##
# Gem::CredentialStore backend that keeps each credential in a 1Password API
# Credential item. The item's title is the account (such as
# +rubygems_api_key+, a host, or a Bundler config key), its built-in
# +credential+ field holds the secret, and the tag
# <tt>rubygems/credentials/<service></tt> is how it is found again and keeps
# RubyGems and Bundler credentials apart.

class Gem::CredentialStore::OnePasswordBackend
  TAG_PREFIX = "rubygems/credentials/"

  def initialize(cli: CLI.new)
    @cli = cli
  end

  def get(service, account)
    item = find(service, account).first
    item && @cli.get(item.id).secret
  end

  def set(service, account, secret)
    existing = find(service, account).first
    item = (existing ? @cli.get(existing.id) : Item.build(account))
           .with_tag(tag(service))
           .with_secret(secret)

    existing ? @cli.edit(item) : @cli.create(item)
    true
  end

  def list(service)
    tagged(service).map(&:title).uniq
  end

  # Every matching item goes, so a duplicate made by hand in the 1Password
  # app does not resurface as the credential after a delete.
  def delete(service, account)
    find(service, account).each { |item| @cli.delete(item) }
    true
  end

  def delete_all(service)
    tagged(service).each { |item| @cli.delete(item) }
    true
  end

  private

  def find(service, account)
    tagged(service).select { |item| item.title == account }
  end

  # op also returns items with nested tags (rubygems/credentials/x/y), so the
  # exact tag is checked again.
  def tagged(service)
    tag = tag(service)
    @cli.list(tag).select { |item| item.tagged?(tag) }
  end

  def tag(service)
    "#{TAG_PREFIX}#{service}"
  end
end
