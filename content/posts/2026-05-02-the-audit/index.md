---
title: "The audit and frontmatter validation"
published: true
description: Build-time site quality report covering links, SEO, a11y, privacy, dependency CVEs, content, and taxonomy whitelists.
date: 2026-05-02
tags: [tooling, validation, audit]
---

`bin/audit` is the build-with-checks script. It rebuilds the site,
walks the output, and writes a markdown report to
`audit/<YYYY-MM-DD-HHMM>.md` covering six categories.

```bash
bin/audit
```

```
Built 194 page(s) in production → _site/
Audit complete: audit/2026-05-21-142800-123456.md (0 error, 4 warn, 174 info)
```

## What's checked

| Category | Checks |
| --- | --- |
| **Links** | Broken internal links and asset references |
| **SEO** | Title length (>60), description length (>160 or missing), duplicate titles |
| **Accessibility** | Images without `alt`, multiple `<h1>` per page, missing skip link, unlabelled `<nav>` |
| **Privacy** | Images, scripts and other files loaded from another site |
| **Performance** | Large pages and oversized images |
| **Security** | Restricted articles and code the browser may block |
| **Dependencies** | Outdated gems via `bundle outdated`, CVEs via `bundle-audit` |
| **Content** | Posts without descriptions, single-use tags, frontmatter validation |

The report opens with a summary table, a **Suggested fixes** code
block listing every `bundle update <gem>` command needed to clear
dependency findings, and then groups findings by category with
severity (`error`, `warn`, `info`) and a suggestion where
applicable.

Open the dated report in `audit/` with a text editor. These reports stay on your computer by default. Keep them private if they include sensitive details.

## Frontmatter validation

The audit reads any `validate:` block in `config/site.yml`:

```yaml
validate:
  country: data/countries.yml
```

Each entry maps a frontmatter field to a YAML whitelist. The audit
flags any value that doesn't appear as a top-level key in the file.

A photo with `country: Syra` (typo) would otherwise build cleanly
and ship as a working page at `/country/syra/` — invisible until
someone notices the missing photos. The audit catches it before
it goes out.

**What to validate**: anything you take from a finite list —
countries, languages, categories, content types. Don't validate
free-form fields like `tags` — typos in tags just create new tag
pages, and that's usually intentional.

## Strict mode

```bash
bin/audit --strict
```

Exits non-zero on any error-severity finding. Wire into CI so
broken-link or missing-alt regressions block merges:

```yaml
# .github/workflows/ci.yml
- run: bundle exec bin/audit --strict
```

Warnings don't fail strict mode — they're informational. To gate
on warnings too, change to `--strict=warn`.

## Dependency security check

New sites include `bundler-audit`. On an older site, run `bundle add bundler-audit --group development` in the site folder. Run `bin/audit --strict` to check for known problems. An unavailable scanner is listed as skipped. If the scanner runs but cannot finish, strict mode stops. Check your internet connection and try again.

## Compared to GitHub Dependabot

GitHub Dependabot does three things `bin/audit` does **not**:

- **Runs continuously.** Dependabot scans your repo daily.
  `bin/audit` is on-demand — run it before deploying or wire it
  into CI.
- **Opens pull requests.** Dependabot creates per-gem PRs with
  the changelog. The audit gives you the exact command but you
  run it yourself.
- **Aggregates across an org.** Dependabot is GitHub-hosted; the
  audit is local.

What `bin/audit` does that Dependabot doesn't:

- **Same report covers links, SEO, accessibility, privacy, and
  content** — not just dependencies.
- **Uses the same `ruby-advisory-db`** Dependabot uses for Ruby,
  just at a single point in time.
- **Keeps a local record.** Compare dated reports to see what changed.

## Automated publication

When enabled, the supplied workflows run `bin/audit --strict`. It builds and checks the website in one step. Errors stop publication. Cloudflare and GitHub Pages upload reports to GitHub Actions. Render builds its own copy after the checks pass.

## See also

- [Accessibility](/guides/accessibility/) — what the audit's a11y
  rules check and why
- [Deploying](/guides/deploying/) — wiring the audit into the
  deploy pipeline
