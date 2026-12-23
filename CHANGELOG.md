# Changelog

Each release lists the Blood version it was tested with. Before 1.0, any release can change the API.

## Unreleased

- Added live reload: the `hyper.dev.Reload` layer and the `hyper.dev.main` runner. The package now also needs the `.Env` and `.Stdio` capabilities.
- Removed `hyper.cdn.tailwind` and `hyper.cdn.basecoat`: Hyperblood doesn't favour a CSS framework. Put the tags in your page's `head` instead.

## 0.1.1 (2026-12-23)

Blood 0.0.19.

- Moved the source into `src/`. The public API is unchanged.
- Added automated checks and more tests.

## 0.1.0 (2026-12-23)

Blood 0.0.19.

- First release: `hyper.html"..."`, elements, documents, htmx-aware responses and CDN tags.
