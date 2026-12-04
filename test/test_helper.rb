# frozen_string_literal: true

$LOAD_PATH.unshift File.expand_path("../lib", __dir__)

require "json"
require "tmpdir"
require "minitest/autorun"

begin
  require "rubygems/credential_store"
rescue LoadError
  abort "These tests need a RubyGems or Bundler that ships rubygems/credential_store."
end

class FakeOpTest < Minitest::Test
  FAKE_BIN = File.expand_path("bin", __dir__)

  def setup
    @dir = Dir.mktmpdir
    @saved_env = ENV.to_h.slice("PATH", "FAKE_OP_DB", "FAKE_OP_LOG", "FAKE_OP_FAIL", "RUBYGEMS_1PASSWORD_VAULT",
                                "OP_SERVICE_ACCOUNT_TOKEN", "OP_ACCOUNT")
    ENV["PATH"] = [FAKE_BIN, ENV.fetch("PATH", nil)].join(File::PATH_SEPARATOR)
    ENV["FAKE_OP_DB"] = File.join(@dir, "db.json")
    ENV["FAKE_OP_LOG"] = File.join(@dir, "argv.log")
    ENV.delete("FAKE_OP_FAIL")
    ENV.delete("RUBYGEMS_1PASSWORD_VAULT")
    ENV.delete("OP_SERVICE_ACCOUNT_TOKEN")
    ENV.delete("OP_ACCOUNT")
    @settings = {}
    Gem::CredentialStore.reset!
  end

  def teardown
    %w[PATH FAKE_OP_DB FAKE_OP_LOG FAKE_OP_FAIL RUBYGEMS_1PASSWORD_VAULT OP_SERVICE_ACCOUNT_TOKEN
       OP_ACCOUNT].each do |k|
      ENV[k] = @saved_env[k]
    end
    @settings.each { |key, value| Gem.configuration[key] = value }
    FileUtils.rm_rf(@dir)
    Gem::CredentialStore.reset!
  end

  def items
    File.exist?(ENV["FAKE_OP_DB"]) ? JSON.parse(File.read(ENV["FAKE_OP_DB"])) : []
  end

  def write_items(list)
    File.write(ENV.fetch("FAKE_OP_DB", nil), JSON.generate(list))
  end

  def gemrc(key, value)
    @settings[key] = Gem.configuration[key] unless @settings.key?(key)
    Gem.configuration[key] = value
  end

  def op_log
    File.exist?(ENV["FAKE_OP_LOG"]) ? File.readlines(ENV["FAKE_OP_LOG"]).map { |l| JSON.parse(l) } : []
  end

  def op_calls
    op_log.map { |entry| entry["argv"] }
  end
end
