# frozen_string_literal: true

require_relative "test_helper"
require "rubygems/credential_store/backends/1password"

class TestItem < Minitest::Test
  Item = Gem::CredentialStore::OnePasswordBackend::Item

  def test_build_has_no_id_in_json
    json = JSON.parse(Item.build("host").to_json)

    assert_equal({ "category" => "API_CREDENTIAL", "title" => "host", "tags" => [], "fields" => [] }, json)
  end

  def test_from_h_defaults_missing_tags_and_fields
    item = Item.from_h("id" => "abc", "title" => "host")

    assert_equal [], item.tags
    assert_equal [], item.fields
    assert_nil item.secret
  end

  def test_to_json_round_trips
    data = { "id" => "abc", "title" => "host", "tags" => ["t"], "fields" => [], "category" => "API_CREDENTIAL" }

    assert_equal data, JSON.parse(Item.from_h(data).to_json)
  end

  def test_with_tag_does_not_duplicate
    item = Item.build("host").with_tag("t")

    assert_equal ["t"], item.with_tag("t").tags
  end

  def test_secret_is_nil_without_a_value
    assert_nil Item.build("host").secret
    assert_nil item_with_credential("id" => "credential").secret
    assert_nil item_with_credential("id" => "credential", "value" => "").secret
  end

  def test_with_secret_keeps_the_existing_field
    item = item_with_credential("id" => "credential", "type" => "CONCEALED", "label" => "API key", "value" => "old")

    assert_equal [{ "id" => "credential", "type" => "CONCEALED", "label" => "API key", "value" => "new" }],
                 item.with_secret("new").fields
  end

  private

  def item_with_credential(field)
    Item.from_h("id" => "abc", "title" => "host", "fields" => [field])
  end
end
