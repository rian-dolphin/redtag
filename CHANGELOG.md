# Changelog

Each release lists the Blood version it was tested with. Before 1.0, any release can change the API.

## Unreleased

Blood 0.0.28.

- Hyperblood is now Redtag, because another Blood framework is called hyper-blood. The package and prefix `hyper` are now `redtag`, blocked values show as `redtag-blocked`, and the repository moved to `rian-dolphin/redtag`.
- Added sign-in sessions: `redtag.sign_in`, `redtag.signed_in`, `redtag.sign_out`, `redtag.sign_out_everywhere` and values that last until sign-out, kept by `redtag.Sessions.Folder`.
- Changes sent by another website are refused with a 403. `Pages.open_to_other_sites` allows chosen addresses.
- A `Routes.live` page runs again every 15 seconds while a browser is connected, and the browser gets an `ended` event once it may no longer listen.
- `redtag.document` turns off htmx's saved copies of pages, unless given `htmx_history: true`.
- Added `ServeOptions.waiting`: up to 1,000 requests can be running or waiting before the answer is 503.
- `redtag.serve` starts the app again when it crashes. `ServeOptions.restart` turns that off, and `redtag.supervise` does it earlier in `main`.
- `redtag.serve` says why it couldn't start, such as a taken port or a repeated route. Blood prints only the error's name.
- Added routing: `redtag.Pages`, `redtag.Routes` with mounts and guards, and typed addresses with `redtag.Path`.
- Added `redtag.serve`, which runs pages on worker threads.
- Added live updates: `Routes.live`, `redtag.follow` and `redtag.publish`. Channels remember recent events, so browsers catch up after a reload or a dropped connection.
- Added background jobs: `redtag.start`, `redtag.start_once` and `redtag.running`.
- `redtag.serve` finishes open requests and running jobs when it is told to stop.
- Added `redtag.Form`, `redtag.redirect` and `redtag.path_value`.
- Added live reload: `redtag.dev.run`, started with `blood run -- dev`. The package now also needs the `.Env` and `.Stdio` capabilities.
- `redtag.html"..."` now uses Blood's own `html` package for escaping. Values can go inside quotes in a script, in attributes without quotes, and can be any number type or `bool`. `style`, `srcset`, `ping` and `@click` attributes are now checked.
- Refused values are left out, with a comment in the page source, instead of showing `redtag-blocked`. Numbers and text in a `style` attribute need a type such as `html.Css.Value.percent(40.0)`. Addresses in `hx-get` and similar are no longer checked.
- `redtag.code` is now `redtag.css` or `redtag.js`. To give your own type an HTML form, implement `html.Render` instead of `redtag.Part`.
- Blood now needs every package you name listed in `deps`, so an app that writes `html.` must add `html`.
- Each `Grant` in an app's `package.blood` now needs `source: .Blood`.
- A generic function of yours that passes its page's return type on to `r.get` and the like now needs `R: redtag.Reply + std.Storable`.
- Removed `redtag.cdn.tailwind` and `redtag.cdn.basecoat`: Redtag doesn't favour a CSS framework. Put the tags in your page's `head` instead.

## 0.1.1 (2026-12-23)

Blood 0.0.19.

- Moved the source into `src/`. The public API is unchanged.
- Added automated checks and more tests.

## 0.1.0 (2026-12-23)

Blood 0.0.19.

- First release: `hyper.html"..."`, elements, documents, htmx-aware responses and CDN tags.
