# ADR-018: Per-Machine Signing and OAuth Credentials via xcconfig

**Status:** Accepted

**Date:** 2026-06-27

**Context:**

The application is built on more than one machine, each signed under a different Apple developer
account — the maintainer's primary account and a personal Apple ID. Two signing settings differ
between those accounts:

- `DEVELOPMENT_TEAM` — the Apple Developer team identifier used for signing.
- The bundle-identifier prefix — an explicit App ID registered to one account cannot be reused by
  another, so each account needs its own reverse-DNS prefix.

Both values were hardcoded in the committed Xcode project file (`DEVELOPMENT_TEAM` and
`PRODUCT_BUNDLE_IDENTIFIER`). Switching machines meant editing a tracked file, which is noisy in git
and easy to commit by accident.

The omg.lol OAuth application credentials (client ID, client secret, and redirect URI) are also
per-developer: each developer registers their own OAuth application. They were documented in a
`.env.sample` file that no build step read.

Unlike the sibling Stash project, the application has no Share Extension, no App Group, no Keychain
access group, and no runtime code that reads the bundle identifier. The change is therefore confined
to build settings — there are no entitlements or `Info.plist` identifiers that must be kept in
lockstep.

**Decision:**

Introduce `Config/Triton.xcconfig` as the single source for `DEVELOPMENT_TEAM`, a new
`TRITON_BUNDLE_PREFIX` build setting, and the three `OMGLOL_*` OAuth settings, and wire it as the
project-level base configuration.

- The committed `Triton.xcconfig` holds the maintainer's defaults for `TRITON_BUNDLE_PREFIX` and
  `DEVELOPMENT_TEAM`, and leaves `OMGLOL_CLIENT_ID`, `OMGLOL_CLIENT_SECRET`, and
  `OMGLOL_REDIRECT_URI` empty.
- `PRODUCT_BUNDLE_IDENTIFIER` in both target build configurations references
  `$(TRITON_BUNDLE_PREFIX).OMG`. `DEVELOPMENT_TEAM` is removed from the project file entirely
  (including the empty target-level overrides) and now comes only from the xcconfig.
- The `GenerateOAuthSecrets` build phase writes an `OAuthSecrets` enum into the derived files
  directory from the three `OMGLOL_*` settings, and `OAuthClientConfiguration.fromBuildSettings()`
  reads it. The credentials are compiled into the binary and do not appear in `Info.plist`. The build
  phase appends `://authenticate` to `OMGLOL_REDIRECT_URI`, so that setting holds the URL scheme only.
- `Triton.xcconfig` ends with `#include? "Triton.local.xcconfig"`. The `?` makes the include optional,
  so a machine drops a gitignored `Config/Triton.local.xcconfig` overriding any setting and it wins.
- `Config/Triton.local.xcconfig.example` is committed as a template; `Config/Triton.local.xcconfig`
  is gitignored.
- `.env.sample` and the `.env` entry in `.gitignore` are removed. The xcconfig files are the only
  place credentials are configured.

**Consequences:**

- _Positive:_ Switching developer accounts no longer touches tracked files. Team and prefix live in
  one place; the bundle identifier derives from the prefix so the two can't drift.
- _Positive:_ The committed defaults keep CI and the primary machine building with zero local setup.
- _Positive:_ OAuth credentials never live in a tracked file.
- _Neutral:_ Building under a second account is a one-time `cp Config/Triton.local.xcconfig.example
  Config/Triton.local.xcconfig` followed by editing the values.
- _Negative:_ A build without `Config/Triton.local.xcconfig` compiles with empty OAuth credentials,
  so signing in to omg.lol does not work until the three `OMGLOL_*` settings are filled in.
- _Negative:_ The base-configuration wiring lives in the project file, so a future "reset project
  settings" in Xcode could drop the reference to `Config/Triton.xcconfig`; verify resolved values with
  `xcodebuild -scheme OMG -showBuildSettings` if signing behaves unexpectedly.

**Related Decisions:**

- [ADR-017: Direct Distribution Outside App Store](ADR-017-direct-distribution-outside-app-store.md) —
  signing and notarization context this configuration feeds into.

**Notes:**

Verify a machine's resolved values with:

```bash
xcodebuild -scheme OMG -showBuildSettings \
  | grep -E 'TRITON_BUNDLE_PREFIX|DEVELOPMENT_TEAM|PRODUCT_BUNDLE_IDENTIFIER|OMGLOL_'
```
