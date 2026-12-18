# Changelog

## 0.3.1 (2026-12-18)

### Security

- Raise the minimum Req, JOSE, Mint and HPAX versions to exclude releases with known advisories.

### Packaging

- Include the changelog and MIT license in the Hex package.

## 0.3.0 (2026-06-10)

### Changed
- `CloudKit.Config.api_path/2` now validates `:container_id` (format) and
  `:environment` (must be "development" or "production") and raises
  `ArgumentError` on invalid values.
- Narrowed token-generation `rescue` to expected error types so programmer errors propagate.

## 0.2.0 (2026-06-09)

- Coordinated version bump across all packages; added missing documentation

## 0.1.0 (2025-04-13)

- Initial release
- CloudKit public database, zones, subscriptions, and asset helpers
- signed-request server-to-server authentication support
