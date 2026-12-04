# rubygems-1password

A [1Password](https://1password.com) backend for the RubyGems credential store
(`Gem::CredentialStore`). It keeps your RubyGems and Bundler API keys in
1Password instead of `~/.gem/credentials`.

> [!NOTE]
> This is an unofficial, community project. It is not affiliated with,
> endorsed by, or supported by 1Password (AgileBits Inc.). 1Password is a
> trademark of AgileBits Inc.

## Background

Historically, the API key `gem push` uses has lived in plain text in
`~/.gem/credentials`, and Bundler's host credentials in plain text in
`.bundle/config`. Anything that can read your home directory, such as a
compromised dependency, editor plugin or build script, can lift those keys
and push a malicious release under your name.

RubyGems and Bundler 4.1.0 (released November 16, 2026) added a credential
store as one of several
[defenses against supply chain attacks](https://dev.to/hsbt/whats-new-in-rubygemsbundler-41-part-2-defenses-against-supply-chain-attacks-e70).
It is off by default. Once enabled, credentials are kept in the operating
system's keychain (macOS Keychain, the Linux Secret Service or Windows
Credential Manager) instead of those files. Other tools can be plugged in by
name: a gem that provides `rubygems/credential_store/backends/<name>` makes
`<name>` a valid `credential_store` value. This gem is that backend for
1Password, so your keys sit in a vault you already use and can be unlocked
with Touch ID.

## Requirements

- RubyGems 4.1 or newer (`gem update --system`), or Bundler 4.1 or newer for Bundler credentials
- The [1Password CLI](https://developer.1password.com/docs/cli/) (`op`) on your
  `PATH`, signed in. Turning on the desktop app integration lets you approve
  each use with Touch ID.

## Usage

```sh
gem install rubygems-1password
```

Then select the backend, either in `~/.gemrc`:

```yaml
:credential_store: 1password
```

which you can append from the shell:

```sh
echo ":credential_store: 1password" >> ~/.gemrc
```

or for one shell:

```sh
export RUBYGEMS_CREDENTIAL_STORE=1password
```

`gem signin` now saves the API key to 1Password, and `gem push` reads it back
from there. Bundler uses the same backend with
`bundle config set --global credential_store 1password`.

Credentials you already have are not moved. [MIGRATING.md](MIGRATING.md)
explains how to revoke them and sign in again so the new ones go to 1Password.

## How credentials are stored

Each credential is an **API Credential** item:

| Item part          | Value                                              |
| ------------------ | -------------------------------------------------- |
| Title              | the account: `rubygems_api_key` for the rubygems.org key, the host for `gem signin --host`, or the config key (`BUNDLE_GEMS__EXAMPLE__COM`) for Bundler |
| `credential` field | the API key (the type's built-in field)            |
| Tag                | `rubygems/credentials/<service>`, e.g. `rubygems/credentials/rubygems` or `rubygems/credentials/bundler` |

RubyGems finds items by tag and title, so don't rename them or remove that
tag. You can add your own tags, notes and fields: when a key is replaced, only
the `credential` field changes.
Secrets are passed to `op` on stdin, never as command arguments.

## Configuration

Settings can go in `~/.gemrc` or in the environment. The environment wins.

```yaml
:credential_store: 1password
:credential_store_1password_vault: Dev Tools
:credential_store_1password_service_account_token_file: ~/.config/op/rubygems-token
```

| `~/.gemrc` key | Environment variable | Effect |
| -------------- | -------------------- | ------ |
| `:credential_store_1password_vault:` | `RUBYGEMS_1PASSWORD_VAULT` | Vault to use. If unset, lookups search every vault and new items go to `op`'s default vault. Required with a service account. |
| `:credential_store_1password_service_account_token_file:` | `OP_SERVICE_ACCOUNT_TOKEN` (the token itself) | Use a [service account](https://developer.1password.com/docs/service-accounts/) instead of your signed-in account. |
| – | `OP_ACCOUNT` | Read by `op` itself; picks the account when you're signed in to several. |

The service account setting in `~/.gemrc` is the path of a file that holds
the token, not the token itself. `gem env` prints every `~/.gemrc` setting, so
a token stored there would leak into anything that output is pasted into. Keep
the file readable only by you (`chmod 600`). The token goes to `op` in its
environment, never as a command argument.

If `op` is missing, signed out or the prompt is declined, RubyGems warns and
falls back to the credentials file.

## Development

```sh
bundle install
bundle exec rake          # tests and RuboCop
bin/smoke-test            # round trip against your real 1Password
```

The tests run against a fake `op` (`test/bin/op`) and never touch your vault.
`bin/smoke-test` uses its own tag (`rubygems/credentials/smoke-test`) and
deletes what it creates.

To release, update `VERSION` and `CHANGELOG.md`, then run `bundle exec rake release`.
