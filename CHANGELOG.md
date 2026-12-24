# Changelog

Each release lists the Blood version it was tested with. Before 1.0, any release can change the API.

## Unreleased

Blood 0.0.22.

- Hyperblood is now Redtag, because another Blood framework is called hyper-blood. The package and prefix `hyper` are now `redtag`, blocked values show as `redtag-blocked`, and the repository moved to `rian-dolphin/redtag`.
- `redtag.serve` starts the app again when it crashes. `ServeOptions.restart` turns that off, and `redtag.supervise` does it earlier in `main`.
- Added routing: `redtag.Pages`, `redtag.Routes` with mounts and guards, and typed addresses with `redtag.Path`.
- Added `redtag.serve`, which runs pages on worker threads.
- Added live updates: `Routes.live`, `redtag.follow` and `redtag.publish`. Channels remember recent events, so browsers catch up after a reload or a dropped connection.
- Added background jobs: `redtag.start`, `redtag.start_once` and `redtag.running`.
- `redtag.serve` finishes open requests and running jobs when it is told to stop.
- Added `redtag.Form`, `redtag.redirect` and `redtag.path_value`.
- Added live reload: `redtag.dev.run`, started with `blood run -- dev`. The package now also needs the `.Env` and `.Stdio` capabilities.
- Removed `redtag.cdn.tailwind` and `redtag.cdn.basecoat`: Redtag doesn't favour a CSS framework. Put the tags in your page's `head` instead.

## 0.1.1 (2026-12-23)

Blood 0.0.19.

- Moved the source into `src/`. The public API is unchanged.
- Added automated checks and more tests.

## 0.1.0 (2026-12-23)

Blood 0.0.19.

- First release: `hyper.html"..."`, elements, documents, htmx-aware responses and CDN tags.
