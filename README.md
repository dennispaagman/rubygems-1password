# rubygems-1password

A [1Password](https://1password.com) backend for the RubyGems credential store
(`Gem::CredentialStore`). It keeps your RubyGems and Bundler API keys in
1Password instead of `~/.gem/credentials`.

> [!NOTE]
> This is an unofficial, community project. It is not affiliated with,
> endorsed by, or supported by 1Password (AgileBits Inc.). 1Password is a
> trademark of AgileBits Inc.

## Background

RubyGems and Bundler used to store API keys in plain text, in
`~/.gem/credentials` and `.bundle/config`. Version 4.1 added a
[credential store](https://dev.to/hsbt/whats-new-in-rubygemsbundler-41-part-2-defenses-against-supply-chain-attacks-e70)
that keeps them in the OS keychain instead, and lets other gems add backends.
This gem adds one for 1Password.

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

## Migrating existing credentials

Existing credentials aren't moved into 1Password: they were kept in plain
text (or in another store), so they are revoked and replaced. You sign out,
delete the old keys, and sign in again, and the new keys go straight into
1Password.

### RubyGems

**Sign out with your current setting.** Do this before switching to
1Password, so it clears wherever the old keys are now: the credentials file,
and the native store if you had `credential_store: true`.

```sh
gem signout
```

**Delete the old keys on the server.** Signing out only forgets the keys
locally; they still work until revoked. On rubygems.org, go to
Settings → API keys and delete the keys for this machine. Do the same on any
other gem host you signed in to with `gem signin --host`.

**Turn on the 1Password store:**

```yaml
# ~/.gemrc
:credential_store: 1password
```

**Sign in again.** The new key goes into 1Password and nothing is written to
the credentials file:

```sh
gem signin
gem signin --host https://gems.example.com   # for each other host
```

### Bundler

Bundler credentials are tokens for private gem sources, so they're replaced at
the provider rather than by signing in.

**Remove each credential with your current setting:**

```sh
bundle config list                          # find your credentials
bundle config unset --global gems.example.com
```

**Revoke the old token** in the provider's settings (GitHub Packages,
Gemfury, Cloudsmith, …) and create a new one.

**Turn on the 1Password store:**

```sh
bundle config set --global credential_store 1password
```

**Store the new token.** Reading it with `read -s` keeps it out of your shell
history:

```sh
read -s "token?Token: "                     # zsh; in fish: read -s token
bundle config set --global gems.example.com "user:$token"
unset token                                 # in fish: set -e token
```

### Check the result

```sh
op item list --tags rubygems/credentials    # one item per credential
gem owner <one-of-your-gems>                # authenticates with the new key
bundle config get gems.example.com          # "Set in the credential store…"
```

`~/.gem/credentials` (or `~/.local/share/gem/credentials`) and
`~/.bundle/config` should hold no keys.

### Rolling back

Same steps the other way round: `gem signout` (removes the 1Password items),
remove `:credential_store: 1password` from `~/.gemrc` and run
`bundle config unset --global credential_store`, then sign in again. Revoke the
keys that were in 1Password on rubygems.org.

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
:credential_store_1password_account: my.1password.com
```

If `op` is missing, signed out or the prompt is declined, RubyGems warns and
falls back to the credentials file.

### Vault

- `~/.gemrc`: `:credential_store_1password_vault:`
- Environment: `RUBYGEMS_1PASSWORD_VAULT`

The vault to use. If unset, lookups search every vault and new items go to
`op`'s default vault. Required with a service account.

### Account

- `~/.gemrc`: `:credential_store_1password_account:`
- Environment: `OP_ACCOUNT`

The account to use when you're signed in to several: its sign-in address
(such as `my.1password.com`), email or account ID.

### Service account

- Environment: `OP_SERVICE_ACCOUNT_TOKEN`

For CI and servers without the 1Password app, set this from your CI secrets to
use a [service account](https://developer.1password.com/docs/service-accounts/).
`op` reads it itself. Set a vault too, since service accounts require one.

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
