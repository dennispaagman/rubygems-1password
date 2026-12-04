# frozen_string_literal: true

require "json"
require "open3"
require_relative "version"
require_relative "item"

##
# Runs the 1Password CLI. Items reach +op+ as JSON on stdin, never as command
# arguments, so secrets do not show up in +ps+ output.
#
# Configuration (an environment variable wins over its ~/.gemrc key):
#
# RUBYGEMS_1PASSWORD_VAULT, +:credential_store_1password_vault:+::
#   Vault to read and write. Defaults to every vault for lookups and op's
#   default vault for new items. Required when using a service account.
# OP_SERVICE_ACCOUNT_TOKEN, +:credential_store_1password_service_account_token_file:+::
#   A service account token, or in ~/.gemrc the path of a file holding one.
#   The token itself does not go in ~/.gemrc because <tt>gem env</tt> prints
#   every setting there.
# OP_ACCOUNT::
#   Read by +op+ itself to pick the account when several are signed in.

class Gem::CredentialStore::OnePasswordBackend::CLI
  Error = Gem::CredentialStore::OnePasswordBackend::Error
  Item = Gem::CredentialStore::OnePasswordBackend::Item

  VAULT_SETTING = :credential_store_1password_vault
  TOKEN_FILE_SETTING = :credential_store_1password_service_account_token_file

  def list(tag)
    Array(json("item", "list", "--tags", tag)).map { |data| Item.from_h(data) }
  end

  def get(id)
    Item.from_h(json("item", "get", id, "--reveal"))
  end

  def create(item)
    run("item", "create", "-", stdin: item.to_json)
  end

  def edit(item)
    run("item", "edit", item.id, stdin: item.to_json)
  end

  def delete(item)
    run("item", "delete", item.id)
  end

  def vault
    presence(ENV.fetch("RUBYGEMS_1PASSWORD_VAULT", nil)) || presence(setting(VAULT_SETTING))
  end

  # op reads OP_SERVICE_ACCOUNT_TOKEN from the environment itself, so the
  # token file is only consulted when that is unset.
  def service_account_token
    return nil if presence(ENV.fetch("OP_SERVICE_ACCOUNT_TOKEN", nil))

    path = presence(setting(TOKEN_FILE_SETTING))
    return nil unless path

    presence(File.read(File.expand_path(path))) or raise Error, "service account token file #{path} is empty"
  rescue SystemCallError => e
    raise Error, "cannot read service account token file #{path}: #{e.message}"
  end

  private

  def json(*)
    out = run(*, "--format", "json")
    JSON.parse(out) unless out.strip.empty?
  end

  def run(*args, stdin: "")
    out, err, status = Open3.capture3(env, "op", *args, *vault_args, stdin_data: stdin)
    return out if status.success?

    raise Error, "op #{args[0, 2].join(" ")} exited with #{status.exitstatus}: #{err.strip}"
  rescue Errno::ENOENT
    raise Error, "the 1Password CLI (op) is not installed or not on PATH"
  end

  def env
    token = service_account_token
    token ? { "OP_SERVICE_ACCOUNT_TOKEN" => token } : {}
  end

  def vault_args
    vault ? ["--vault", vault] : []
  end

  def setting(key)
    Gem.configuration[key]
  end

  def presence(value)
    value = value.to_s.strip
    value unless value.empty?
  end
end
