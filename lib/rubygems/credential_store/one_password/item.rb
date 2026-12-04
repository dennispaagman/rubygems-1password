# frozen_string_literal: true

require "json"
require_relative "version"

##
# A 1Password item as +op+ reads and writes it in JSON. Everything this gem
# does not model is carried in +rest+, so updating a stored item keeps the
# notes, sections and fields added in the 1Password app.

Gem::CredentialStore::OnePasswordBackend::Item = Data.define(:id, :title, :tags, :fields, :rest) do
  self::CATEGORY = "API_CREDENTIAL"
  self::SECRET_FIELD = { "id" => "credential", "type" => "CONCEALED", "label" => "credential" }.freeze

  def self.build(title)
    new(id: nil, title: title, tags: [], fields: [], rest: { "category" => self::CATEGORY })
  end

  def self.from_h(data)
    rest = data.dup
    new(
      id: rest.delete("id"),
      title: rest.delete("title"),
      tags: rest.delete("tags") || [],
      fields: rest.delete("fields") || [],
      rest: rest
    )
  end

  def tagged?(tag)
    tags.include?(tag)
  end

  def with_tag(tag)
    tagged?(tag) ? self : with(tags: [*tags, tag])
  end

  def secret
    value = secret_field&.fetch("value", nil)
    value unless value.to_s.empty?
  end

  def with_secret(secret)
    current = secret_field
    updated = (current || self.class::SECRET_FIELD).merge("value" => secret)
    with(fields: if current
                   fields.map { |f| f.equal?(current) ? updated : f }
                 else
                   [*fields, updated]
                 end)
  end

  def to_json(*)
    JSON.generate(rest.merge("id" => id, "title" => title, "tags" => tags, "fields" => fields).compact)
  end

  private

  def secret_field
    fields.find { |f| f["id"] == self.class::SECRET_FIELD["id"] }
  end
end
