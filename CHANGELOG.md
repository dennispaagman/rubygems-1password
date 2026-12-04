# Changelog

All notable changes to this project are documented here. The format is based
on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project
adheres to [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [0.1.0]

### Added

- `1password` backend for `Gem::CredentialStore`, storing each credential as
  a tagged API Credential item through the 1Password CLI.
- Vault and service account token file settings in `~/.gemrc`, with
  environment variable overrides.
- Migration guide: revoke existing credentials and sign in again to store new ones in 1Password.

[Unreleased]: https://github.com/dennispaagman/rubygems-credential-store-1password/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/dennispaagman/rubygems-credential-store-1password/releases/tag/v0.1.0
