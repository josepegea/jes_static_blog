# Update Plan

Plan to move the site from its 2022-era toolchain to current versions, one
small, verifiable step at a time. Each phase ends with a working build whose
output can be compared with the previous one, and with a commit.

## Where we are (Nov 2026)

| Component        | Current           | Latest available            |
|------------------|-------------------|-----------------------------|
| Ruby             | 3.1.0 (EOL)       | 4.0.9                       |
| Bundler          | 2.3.4             | ships with Ruby 4.0         |
| nanoc            | 4.12.6            | 4.14.8 (needs Ruby >= 3.2)  |
| Sass             | Ruby Sass 3.4.25 (dead, pulled in via `compass`) | Dart Sass via `sass-embedded` 1.108 |
| kramdown         | 2.4.0             | 2.6.1                       |
| activesupport    | 7.0.3             | 8.1.x                       |
| adsf             | 1.4.6             | 1.5.3                       |
| guard-nanoc      | 2.1.9             | 2.1.11                      |
| builder / rake / webrick | 3.2.4 / 13.0.6 / 1.7.0 | 3.3.0 / 13.4.2 / 1.9.2 |
| nixpkgs (flake)  | nixos-24.05 (pinned for GCC 13) | current stable |

Things found while surveying the code:

- **`compass` and `bootstrap-sass` are unused.** `content/stylesheet.scss` has no
  `@import`s and defines its own mixins; no layout references Bootstrap. Their
  only real effect is dragging in Ruby Sass 3.4, which is what nanoc's `:sass`
  filter currently uses. They also pull `autoprefixer-rails`/`execjs`.
- **`rb-readline`** is not needed on modern Ruby (Reline is built in).
- **`pry-byebug`** can be replaced by the `debug` gem bundled with Ruby, if a
  debugger is still wanted.
- **`require 'active_support/dependencies'`** in `lib/default.rb` is a leftover
  from the classic autoloader. The only ActiveSupport features used are
  `blank?`/`present?` (`lib/default.rb`, `lib/site_config.rb`).
- **Mutating string literals** (`res = ""` then `res << ...` in
  `lib/default.rb` and `lib/basic_translation.rb`) triggers "chilled string"
  deprecation warnings since Ruby 3.4.
- `YAML.load_file` (locales, deploy config) is fine under Psych 4 since the
  files only contain plain strings/booleans.
- The legacy identifier/pattern mode (`identifier_type: legacy`,
  `string_pattern_type: legacy`) is still supported by nanoc 4.14. Migrating
  away from it is optional and out of scope here (see "Later").

## Ground rules

- **Never `rm -rf site/output`** — it is the `gh-pages` checkout. Use
  `rake clean`.
- One phase per commit (or a few commits), on a branch (`modernize`), merged
  to `master` only after the final deploy check.
- Do not deploy until Phase 6.
- After every step: `bundle exec nanoc` builds without errors, then
  `bundle exec nanoc check internal_links`, then compare output with the
  baseline (see Phase 0).

## Phase 0 — Baseline and safety net ✅

Done on branch `modernize`:

- Current stack (Ruby 3.1.0, Bundler 2.3.4, nanoc 4.12.6) builds cleanly
  from scratch: 37 source files → 37 output files, ~0.4s, no warnings.
- Added `nokogiri` to the Gemfile: `nanoc check internal_links` cannot run
  without it. The check passes.
- New rake tasks in `site/Rakefile`:
  - `rake baseline` — builds and snapshots `output/` (minus `.git`) to
    `../../jes_static_blog_baseline` (i.e. next to the repo; override with
    `BASELINE=/path`).
  - `rake compare` — wipes `tmp/` and `output/*`, rebuilds, runs the internal
    links check and `diff -r`s against the baseline.
- Baseline snapshot taken at `/home/jes/Code/jes_static_blog_baseline`.

**Finding:** `site/output/` currently has **no `.git` directory**, so it is
not a `gh-pages` checkout and `rake deploy` would not work as-is. It must be
re-created (see `howto_doc/MoveToGitHubPages.md`) before Phase 6.

From here on, after each step run `cd site && bundle exec rake compare`.
Expected differences (generator version strings, CSS formatting) are noted
per phase below.

## Phase 1 — Remove dead weight and replace Ruby Sass (still Ruby 3.1, nanoc 4.12) ✅

Done:

- Removed `compass`, `bootstrap-sass`, `rb-readline` (and with them Ruby
  Sass 3.4, `sassc`, `autoprefixer-rails`, `execjs`, `chunky_png`).
- Added `nanoc-dart-sass` (resolved to 1.0.3 with `sass-embedded` 1.102) in
  the `:nanoc` Gemfile group — nanoc only auto-requires plugins from that
  group; outside it the `dart_sass` filter is "unknown".
- `Rules`: `filter :dart_sass, syntax: 'scss'`. No Dart Sass deprecation
  warnings for `stylesheet.scss`.
- Only `stylesheet.css` changed. Besides whitespace, the differences are
  equivalent: `@charset "UTF-8"` added, `"\2022"` emitted as a literal `•`,
  one `transparent` emitted as `rgba(0,0,0,0)`.
- Dropped `/site/.sass-cache/` from `.gitignore`.
- Original snapshot kept at `../jes_static_blog_baseline_phase0`; the main
  baseline was refreshed with the Dart Sass output.

Original steps:

1. Gemfile: remove `compass`, `bootstrap-sass`, `rb-readline`.
2. Add `nanoc-dart-sass` `~> 1.0` (1.0.4 supports nanoc 4.12 and Ruby 3.1;
   brings `sass-embedded`).
3. In `site/Rules`, change `filter :sass, :syntax => :scss` to
   `filter :dart_sass, syntax: 'scss'` (check the gem's README for the exact
   option names).
4. Build. Dart Sass may emit deprecation warnings (e.g. `/` division,
   color functions); fix them in `stylesheet.scss`.
5. Compare `output/stylesheet.css` with the baseline. Formatting will differ;
   compare semantically (e.g. normalize both with a CSS beautifier, or just
   eyeball the rendered pages in `rake view` on desktop and phone widths).
   All other files should be identical.
6. Remove `/site/.sass-cache/` from `.gitignore` if nothing creates it anymore.

## Phase 2 — Latest nanoc and gems that still run on Ruby 3.1 ✅

Done:

- nanoc 4.12.6 → 4.13.5 (`~> 4.13.5`), nanoc-dart-sass 1.0.4. 4.12.21 was
  skipped as a resting point: `nanoc-checking` 1.0.6 crashes with it
  (`ANSIStringColorizer.new`), the pair only matches again from 4.13.
- nanoc-core now depends on the `psych` gem, which needs libyaml headers:
  added `pkgs.libyaml` to `flake.nix`.
- `bundle update`: activesupport 7.2.4, kramdown 2.6.1, adsf 1.5.3, rack 3.2
  (+ rackup), builder 3.3.0, webrick 1.9.2, guard 2.21. `nanoc view` still
  serves fine.
- `lib/default.rb`: `active_support/dependencies` → `active_support/core_ext/object/blank`
  (with AS 7.2 the old require no longer provided `present?`, so the build
  failed until this was changed).
- Mutated string literals now start as `+""`.
- `rake compare` ignores the `<meta name="generator">` line (nanoc version).
- Output identical to the baseline.

Original steps:

1. `nanoc` `4.12.6` → `4.12.21` (bug-fix only), build and compare.
2. `nanoc` → `~> 4.13` (4.13.5 is the last release that supports Ruby 3.1).
   Read the 4.13 release notes for deprecations; build and compare.
3. `bundle update` the remaining gems (kramdown, activesupport within 7.x,
   adsf, guard-nanoc, builder, rake, webrick, pry…). Watch kramdown output in
   the diff: minor versions occasionally change generated HTML (ids, smart
   quotes, footnotes).
4. Code tidy-up that does not depend on the Ruby version:
   - `lib/default.rb`: replace `require 'active_support'` +
     `require 'active_support/dependencies'` with
     `require 'active_support/core_ext/object/blank'`.
   - Replace mutated literals (`res = ""`, `str = ""`) with `+""` or
     `String.new`, or rewrite with interpolation / `Array#join`.

## Phase 3 — Ruby 3.1 → 3.4 (stepping stone) ✅

Done:

- `flake.nix`: nixpkgs `nixos-24.05` → `nixos-26.05` (GCC 15), GCC pin
  comment removed, nixpkgs-ruby updated. (`nixos-26.11` was branched but not
  yet released at the time; bump later.)
- Ruby 3.4.13; gems reinstalled from scratch, all native extensions build
  with GCC 15. Bundler 4.1.1 in the lockfile.
- `RUBYOPT=-W:deprecated` build: no warnings at all.
- Output identical to the baseline; `nanoc view` works.

Original steps:

Going through 3.4 isolates Ruby-language changes from the nanoc 4.14 jump.

1. Update `flake.nix`: move `nixpkgs` to the current stable channel and drop
   the GCC 13 comment/pin (it was only needed for Ruby 3.1 + old `ffi`/`sassc`,
   both gone or updated by now). `nix flake update`.
2. Set `.ruby-version` to the latest 3.4.x; re-enter `nix develop`.
3. Wipe and reinstall gems: `rm -rf .bundle/vendor && bundle install`.
   Update Bundler: `bundle update --bundler`.
4. Run with deprecation warnings enabled to catch anything left over:
   `RUBYOPT=-W:deprecated bundle exec nanoc`. Gems removed from the default set
   in 3.4 (`base64`, `bigdecimal`, `mutex_m`, `logger`…) should now come in as
   declared dependencies; add any that a gem fails to `require`.
5. Build and compare.

## Phase 4 — Ruby 3.4 → 4.0 and nanoc 4.14 ✅

Done:

- Ruby 4.0.10 (ships Bundler 4.0.20; lockfile stays on 4.1.1).
- nanoc 4.14.8 (`~> 4.14`), nanoc-dart-sass 2.0.0 (sass-embedded 1.108.2),
  activesupport 8.1.4.1 (`~> 8.1`), everything else `bundle update`d.
- `RUBYOPT=-W:deprecated` build: no warnings. Output (including both Atom
  feeds and the sitemap) identical to the baseline; internal links ok.
- `nanoc view` serves; `guard list` still finds the Nanoc plugin.

Original steps:

1. `.ruby-version` → latest 4.0.x; reinstall gems as in Phase 3.
2. Gemfile: `nanoc` → `~> 4.14`, `nanoc-dart-sass` → `~> 2.0`.
3. `activesupport` → `~> 8.1` (only `blank?`/`present?` are used, so this
   should be uneventful).
4. `bundle update`, build with `-W:deprecated`, compare.
5. Check the nanoc helpers still used: `Rendering`, `LinkTo`, `Blogging`
   (`atom_feed`, `sorted_articles`, `attribute_to_time`), `Text`,
   `XMLSitemap`. Validate both Atom feeds (`/en/feed.xml`, `/es/feed.xml`)
   and the sitemap in the output diff.

## Phase 5 — Tooling and docs ✅

Done:

- `nanoc live` used to come from `guard-nanoc`'s fallback command (the real
  `nanoc-live` gem was never installed, so `nanoc compile --watch` didn't
  work). Replaced `guard-nanoc` with `nanoc-live` 1.1.1 in the `:nanoc`
  group and deleted `site/Guardfile`. `rake live` serves, recompiles on
  change and injects live reload (always on; there is no `-L` flag).
  Unlike the old Guardfile it does not watch `config/`.
- Optional `:debug` group: `pry`/`pry-byebug` → `debug` 1.11. (`pry` itself
  stays in the lockfile: `nanoc-cli` 4.14 depends on it for `nanoc shell`.)
- Gemfile rewritten with `~>` constraints for every direct dependency, and
  short comments on why each gem is there.
- `CLAUDE.md` updated (versions, Dart Sass, `nanoc-live`, `:nanoc` group,
  `rake baseline`/`compare`). Removed `howto_doc/AutoCompileWithGuard.md`
  and `howto_doc/DeployRailsPlayground.md`; rewrote
  `howto_doc/StartingLocalServer.md`.
- Lockfile platforms left as they are (`arm64-darwin`, `x86_64-linux`):
  harmless, and keeps the option of building on a Mac.
- Output identical to the baseline.

Original steps:

1. Decide between `nanoc live` and Guard. `rake live` already covers
   rebuild-and-serve; if Guard isn't used anymore, drop `guard-nanoc`, the
   `Guardfile` and the `:nanoc` Gemfile group.
2. Replace `pry`/`pry-byebug` with `debug` (or drop the optional group).
3. Pin versions in the Gemfile with pessimistic constraints (`~> 4.14`, etc.)
   instead of the exact `'4.12.6'`, so future `bundle update`s are routine.
4. Update `CLAUDE.md` (versions, Sass filter, flake notes) and prune obsolete
   notes in `howto_doc/` (e.g. `AutoCompileWithGuard.md`,
   `DeployRailsPlayground.md`).
5. Optional: Gemfile platforms — drop `arm64-darwin-20` if the site is only
   built on NixOS now, or `bundle lock --add-platform` for the current ones.

## Phase 6 — Deploy check

Progress:

- `site/output` re-created as a clone on `gh-pages` tracking
  `origin/gh-pages`; `nanoc deploy --dry-run` works.
- Piwik and Disqus disabled for deploys: stats.josepegea.com is down and
  comments are no longer wanted. `rake deploy` no longer forces
  `track_stats=true`; new `show_comments: false` flag in `config/deploy.yml`
  gates the posts' `has_comments`. Env overrides are now parsed as YAML
  (`NANOC_CONF_x=false` used to be the truthy string `"false"`).
  Baseline refreshed (only change: Disqus block gone from the 4 posts).
- Known: sitemap `<lastmod>` comes from file mtimes, which reflect the last
  checkout of the repo, not real edit dates.

Steps:

1. Final full compare against the baseline; every remaining difference
   should be explained (CSS formatting, nanoc generator version, intentional
   fixes).
2. `rake view` and click through both languages, a few blog posts, CV,
   feeds, and the redirect pages (`cv.html`, `contact.html`).
3. Confirm `site/output` is still a valid `gh-pages` checkout
   (`git -C site/output status`), then `rake deploy`.
4. Verify https://www.josepegea.com (stylesheet loads, no Piwik or Disqus
   snippets), merge `modernize` into `master`.

## Later (not part of this update)

- Move off `identifier_type: legacy` / `string_pattern_type: legacy` to
  full identifiers and glob patterns. This touches `Rules`, every
  `@items['/stylesheet/']` lookup, and the `/<lang>/` regex in
  `language_code_of`; worth its own branch.
- Consider replacing the meta-refresh redirect pages and the Piwik snippet
  (is the Piwik/Matomo server still alive?).
- A tiny CI job (GitHub Actions) that runs `nanoc` and `nanoc check` on push.
