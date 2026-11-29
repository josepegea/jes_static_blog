# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

Personal bilingual (English/Spanish) website and blog for josepegea.com, built with **Nanoc 4.14** (Ruby 4.0, see `.ruby-version`). The Nanoc site lives in `site/`; `howto_doc/` holds historical notes on setup and deployment. There is no test suite.

## Commands

On NixOS, enter the dev shell first with `nix develop` (see `flake.nix`: Ruby from `.ruby-version` via nixpkgs-ruby, gems installed locally into `.bundle/vendor`). Nanoc plugins (`nanoc-dart-sass`, `nanoc-live`) must stay in the Gemfile's `:nanoc` group, which is the only group nanoc auto-requires. The `debug` gem lives in an optional `:debug` group (`bundle config set --local with debug`).

All commands run from `site/` (after `bundle install` at the repo root):

- `bundle exec rake` / `rake build` — compile the site into `site/output/` (`bundle exec nanoc`)
- `rake view` — build and serve at http://localhost:3000/
- `rake live` — `nanoc live` from the `nanoc-live` gem (serve + rebuild on changes to `content/`, `layouts/`, `lib/`, `Rules`, `nanoc.yaml`, with browser live reload; restart it after editing `config/deploy.yml`)
- `bundle exec nanoc check internal_links` — validate internal links (needs `nokogiri`)
- `rake baseline` / `rake compare` — snapshot `output/` to `../../jes_static_blog_baseline` (override with `BASELINE=`), then rebuild from scratch, check links and diff against it (ignoring the generator meta tag). Use it to verify that toolchain changes don't alter the output
- `rake deploy` — clean, build with the flags in `config/deploy.yml` (plus any `NANOC_CONF_*` env overrides), then `nanoc deploy` to the `gh-pages` branch (GitHub Pages; custom domain via `content/CNAME`)

## Deployment caveat: `site/output/` is a git repo

`site/output/` is gitignored in the main repo but is itself a separate git checkout of the `gh-pages` branch, used by `nanoc deploy` (kind: git). **Never `rm -rf site/output`** — only clear its contents (`rake clean` does `rm -rf output/*`). Deleting the directory breaks deploys; recovery steps are in `howto_doc/MoveToGitHubPages.md`.

## Architecture

- **Legacy identifiers**: `nanoc.yaml` uses `identifier_type: legacy` and `string_pattern_type: legacy`, so `Rules` patterns match identifiers like `/en/blog/foo/` (no extensions) and use `*` globs. Items with `.md` go through `erb` → `kramdown` → layout; other text items go through `erb` → layout; `xml`/`txt` (feeds, sitemap) get `erb` only; `scss` is compiled to CSS with Dart Sass (`filter :dart_sass`). Pages route to `/<identifier>/index.html`.
- **Multilingual model** (`lib/basic_translation.rb`): content is under `content/en/` and `content/es/`. Translated versions of the same page share a `canonical_identifier` front-matter value (e.g. `'/blog/20191123-ruby-development-market'`) and set `language: en|es`. Helpers resolve links by canonical identifier + language:
  - `l_link_to(label, canonical_id, lang)` / `l_url_for(...)` — always use these for internal links rather than hard-coded paths; they fall back to another language if a translation is missing and raise if the canonical id doesn't exist.
  - `layout_for_item` picks a localized layout `/<lang>/<layout>/` if present, else the generic one (`layouts/default.html`, `bare.html`, `none.html`). Front matter `layout:` overrides `default`.
  - UI strings come from `locales/en.yml` / `locales/es.yml` via `t('layout.options.home')` (`lib/locale_manager.rb`); a missing key raises at compile time, so add keys to both files.
- **Blog posts**: `content/<lang>/blog/YYYYMMDD-slug.md` with front matter `kind: article`, `created_at`, `canonical_identifier`, `language`, `title`, `abstract`, `tags`, optional `has_comments`. `get_last_news` (`lib/default.rb`) lists articles deduplicated by canonical identifier, choosing the requested language's version.
- **Markdown + HTML blocks**: inside `.md` files, use `md_enclose_block` / `md_begin_block` / `md_end_block` (`lib/default.rb`) to wrap Markdown in HTML containers so kramdown keeps parsing the inner Markdown.
- **Deploy-time config** (`lib/site_config.rb`): `config/deploy.yml` holds flags (`track_stats`, `piwik_site`, `show_subscribe_form`, `show_comments`) read in layouts via `SiteConfig.deploy 'key'`; each can be overridden with an env var `NANOC_CONF_<key>` (parsed as YAML, so `false` is false). Piwik tracking (`track_stats`, stats.josepegea.com is down) and Disqus comments (`show_comments`, gates the posts' `has_comments`) are currently off.
- Root-level `content/*.html` files like `cv.html` and `contact.html` are meta-refresh redirects (layout `none`); `content/index.md` is the language chooser (layout `bare`).
