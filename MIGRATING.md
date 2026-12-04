# Migrating to 1Password

Existing credentials aren't moved into 1Password: they were kept in plain
text (or in another store), so they are revoked and replaced. You sign out,
delete the old keys, and sign in again, and the new keys go straight into
1Password.

## Before you start

You need RubyGems 4.1 or newer, the gem, and a signed-in `op`:

```sh
gem update --system
gem install rubygems-credential-store-1password
op whoami
```

Optionally choose the vault new items go to (otherwise `op`'s default,
usually Private):

```yaml
# ~/.gemrc
:credential_store_1password_vault: Dev Tools
```

## 1. RubyGems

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

## 2. Bundler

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

## Check the result

```sh
op item list --tags rubygems/credentials    # one item per credential
gem owner <one-of-your-gems>                # authenticates with the new key
bundle config get gems.example.com          # "Set in the credential store…"
```

`~/.gem/credentials` (or `~/.local/share/gem/credentials`) and
`~/.bundle/config` should hold no keys.

## Rolling back

Same steps the other way round: `gem signout` (removes the 1Password items),
remove `:credential_store: 1password` from `~/.gemrc` and run
`bundle config unset --global credential_store`, then sign in again. Revoke the
keys that were in 1Password on rubygems.org.
