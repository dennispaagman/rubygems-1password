# frozen_string_literal: true

require_relative "test_helper"
require "rubygems/credential_store/backends/1password"

class TestOnePasswordBackend < FakeOpTest
  Backend = Gem::CredentialStore::OnePasswordBackend
  HOST = "https://rubygems.org"

  def backend
    @backend ||= Backend.new
  end

  def test_registers_under_1password
    assert_instance_of Backend, Gem::CredentialStore.resolve_backend("1password")
  end

  def test_get_returns_nil_when_absent
    assert_nil backend.get("rubygems", HOST)
  end

  def test_set_then_get_round_trips
    assert backend.set("rubygems", HOST, "rubygems_abc123")
    assert_equal "rubygems_abc123", backend.get("rubygems", HOST)

    item = items.first

    assert_equal HOST, item["title"]
    assert_equal "API_CREDENTIAL", item["category"]
    assert_equal ["rubygems/credentials/rubygems"], item["tags"]
  end

  def test_update_keeps_what_was_added_in_1password
    backend.set("rubygems", HOST, "a")
    write_items(items.map do |item|
      item.merge(
        "tags" => item["tags"] + ["work"],
        "fields" => item["fields"] + [{ "id" => "custom", "label" => "owner", "value" => "me" }]
      )
    end)

    backend.set("rubygems", HOST, "b")

    item = items.first

    assert_equal "b", backend.get("rubygems", HOST)
    assert_equal ["rubygems/credentials/rubygems", "work"], item["tags"]
    assert_equal "me", item["fields"].find { |f| f["label"] == "owner" }["value"]
  end

  def test_new_item_is_sent_without_an_id
    backend.set("rubygems", HOST, "a")

    template = JSON.parse(op_log.find { |entry| entry["argv"][0, 2] == %w[item create] }["stdin"])

    refute template.key?("id")
  end

  def test_get_reads_the_concealed_value
    backend.set("rubygems", HOST, "a")

    assert_equal "a", backend.get("rubygems", HOST)
    assert(op_calls.select { |call| call[0, 2] == %w[item get] }.all? { |call| call.include?("--reveal") })
  end

  def test_list_filters_by_tag_in_op
    backend.list("rubygems")

    assert_equal ["--tags", "rubygems/credentials/rubygems"], op_calls.first[2, 2]
  end

  def test_secret_never_appears_on_argv
    backend.set("rubygems", HOST, "s3cret-key")
    backend.set("rubygems", HOST, "s3cret-key-2")
    backend.get("rubygems", HOST)

    refute(op_calls.flatten.any? { |arg| arg.include?("s3cret") })
  end

  def test_set_updates_existing_item_in_place
    backend.set("rubygems", HOST, "first")
    backend.set("rubygems", HOST, "second")

    assert_equal 1, items.size
    assert_equal "second", backend.get("rubygems", HOST)
    assert(op_calls.any? { |call| call[0, 2] == %w[item edit] })
  end

  def test_services_are_isolated
    backend.set("rubygems", HOST, "gem-key")
    backend.set("bundler", HOST, "bundler-key")

    assert_equal "gem-key", backend.get("rubygems", HOST)
    assert_equal "bundler-key", backend.get("bundler", HOST)
    assert_equal [HOST], backend.list("rubygems")
  end

  def test_nested_tags_are_not_matched
    backend.set("rubygems/other", HOST, "nested")

    assert_nil backend.get("rubygems", HOST)
    assert_empty backend.list("rubygems")
  end

  def test_list_returns_accounts
    backend.set("rubygems", HOST, "a")
    backend.set("rubygems", "https://gems.example.com", "b")

    assert_equal [HOST, "https://gems.example.com"].sort, backend.list("rubygems").sort
  end

  def test_delete_removes_item_and_tolerates_absence
    backend.set("rubygems", HOST, "a")

    assert backend.delete("rubygems", HOST)
    assert_nil backend.get("rubygems", HOST)
    assert backend.delete("rubygems", HOST)
  end

  def test_delete_removes_duplicates
    backend.set("rubygems", HOST, "a")
    write_items(items + items.map { |i| i.merge("id" => "dup") })

    backend.delete("rubygems", HOST)

    assert_empty items
  end

  def test_duplicates_resolve_to_the_first_listed_item
    backend.set("rubygems", HOST, "first")
    write_items(items + items.map { |i| i.merge("id" => "dup", "fields" => [i["fields"][0].merge("value" => "dup")]) })

    assert_equal "first", backend.get("rubygems", HOST)
    assert_equal [HOST], backend.list("rubygems")

    backend.set("rubygems", HOST, "updated")

    assert_equal(%w[updated dup], items.map { |i| i["fields"][0]["value"] })
  end

  def test_delete_all_only_touches_its_service
    backend.set("rubygems", HOST, "a")
    backend.set("rubygems", "https://gems.example.com", "b")
    backend.set("bundler", HOST, "c")

    assert backend.delete_all("rubygems")
    assert_empty backend.list("rubygems")
    assert_equal "c", backend.get("bundler", HOST)
  end

  def test_vault_from_environment
    ENV["RUBYGEMS_1PASSWORD_VAULT"] = "Work"
    backend.set("rubygems", HOST, "a")

    assert_equal "Work", items.first.dig("vault", "name")
    assert(op_calls.all? { |call| call.include?("--vault") })
  end

  def test_vault_from_gemrc
    gemrc(:credential_store_1password_vault, "Gems")
    backend.set("rubygems", HOST, "a")

    assert_equal "Gems", items.first.dig("vault", "name")
  end

  def test_vault_environment_wins_over_gemrc
    gemrc(:credential_store_1password_vault, "Gems")
    ENV["RUBYGEMS_1PASSWORD_VAULT"] = "Work"
    backend.set("rubygems", HOST, "a")

    assert_equal "Work", items.first.dig("vault", "name")
  end

  def test_service_account_token_file_from_gemrc
    token_file = File.join(@dir, "token")
    File.write(token_file, "ops_token123\n")
    gemrc(:credential_store_1password_service_account_token_file, token_file)
    backend.set("rubygems", HOST, "a")

    assert(op_log.all? { |entry| entry["token"] == "ops_token123" })
    refute(op_calls.flatten.any? { |arg| arg.include?("ops_token123") })
  end

  def test_service_account_token_environment_wins_over_gemrc
    gemrc(:credential_store_1password_service_account_token_file, File.join(@dir, "missing"))
    ENV["OP_SERVICE_ACCOUNT_TOKEN"] = "ops_from_env"
    backend.list("rubygems")

    assert_equal "ops_from_env", op_log.first["token"]
  end

  def test_unreadable_token_file_raises
    gemrc(:credential_store_1password_service_account_token_file, File.join(@dir, "missing"))

    missing = File.join(@dir, "missing")
    reason = assert_raises(Errno::ENOENT) { File.read(missing) }.message

    error = assert_raises(Backend::Error) { backend.list("rubygems") }
    assert_equal "cannot read service account token file #{missing}: #{reason}", error.message
    assert_empty op_log
  end

  def test_empty_token_file_raises
    token_file = File.join(@dir, "token")
    File.write(token_file, " \n")
    gemrc(:credential_store_1password_service_account_token_file, token_file)

    error = assert_raises(Backend::Error) { backend.list("rubygems") }
    assert_equal "service account token file #{token_file} is empty", error.message
    assert_empty op_log
  end

  def test_no_token_by_default
    backend.list("rubygems")

    assert_nil op_log.first["token"]
  end

  def test_op_failure_raises_with_stderr
    ENV["FAKE_OP_FAIL"] = "You are not currently signed in."

    error = assert_raises(Backend::Error) { backend.get("rubygems", HOST) }
    assert_equal "op item list exited with 1: [ERROR] You are not currently signed in.", error.message
  end

  def test_missing_op_raises_clear_error
    ENV["PATH"] = @dir

    error = assert_raises(Backend::Error) { backend.get("rubygems", HOST) }
    assert_match(/not installed/, error.message)
  end

  def test_store_falls_back_and_remembers_failed_read
    ENV["FAKE_OP_FAIL"] = "You are not currently signed in."
    warnings = []
    Gem::CredentialStore.warn_handler = ->(message) { warnings << message }
    store = Gem::CredentialStore.for("1password")

    assert_nil store.get(HOST)
    assert store.read_failed?(HOST)
    assert_match(/not currently signed in/, warnings.first)
  end

  def test_through_credential_store
    store = Gem::CredentialStore.for("1password")

    assert_predicate store, :available?
    assert store.set(HOST, "rubygems_xyz")
    assert_equal "rubygems_xyz", store.get(HOST)
    assert_equal [HOST], store.list
    assert store.delete_all
    assert_empty items
  end
end
