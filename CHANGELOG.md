# Changelog

Each release lists the Blood version it was tested with. Before 1.0, any release can change the API.

## Unreleased

Blood 0.0.22.

- `hyper.serve` starts the app again when it crashes. `ServeOptions.restart` turns that off, and `hyper.supervise` does it earlier in `main`.
- Added routing: `hyper.Pages`, `hyper.Routes` with mounts and guards, and typed addresses with `hyper.Path`.
- Added `hyper.serve`, which runs pages on worker threads.
- Added live updates: `Routes.live`, `hyper.follow` and `hyper.publish`. Channels remember recent events, so browsers catch up after a reload or a dropped connection.
- Added background jobs: `hyper.start`, `hyper.start_once` and `hyper.running`.
- `hyper.serve` finishes open requests and running jobs when it is told to stop.
- Added `hyper.Form`, `hyper.redirect` and `hyper.path_value`.
- Added live reload: `hyper.dev.run`, started with `blood run -- dev`. The package now also needs the `.Env` and `.Stdio` capabilities.
- Removed `hyper.cdn.tailwind` and `hyper.cdn.basecoat`: Hyperblood doesn't favour a CSS framework. Put the tags in your page's `head` instead.

## 0.1.1 (2026-12-23)

Blood 0.0.19.

- Moved the source into `src/`. The public API is unchanged.
- Added automated checks and more tests.

## 0.1.0 (2026-12-23)

Blood 0.0.19.

- First release: `hyper.html"..."`, elements, documents, htmx-aware responses and CDN tags.
