# Hyperblood

[![CI](https://github.com/rian-dolphin/hyperblood/actions/workflows/ci.yml/badge.svg)](https://github.com/rian-dolphin/hyperblood/actions/workflows/ci.yml)

HTML-first web apps in [Blood](https://github.com/anomalyco/blood): render on the server, swap fragments with [htmx](https://htmx.org), add JavaScript only where you want it.

> [!WARNING]
> Experimental. Blood is pre-alpha and changes without backward compatibility. This version is for Blood **0.0.19**.

```rust
fn post_list(posts: Vec<Post>) -> hyper.Html {
    let items = posts.map { p => hyper.html"<li><a href='/blog/${p.slug}'>${p.title}</a></li>" }
    hyper.html"<ul id='post-list'>$items</ul>"
}
```

## Try the example

```sh
git clone https://github.com/rian-dolphin/hyperblood.git
cd hyperblood
blood pkg fetch  # once, to download the packages it uses
cd examples/site
blood run -- dev   # http://localhost:8099
```

It has a home page, htmx search and Markdown posts, styled with Tailwind and Basecoat from a CDN.

## What you get

- **`hyper.html"..."`** writes HTML with `$name` and `${expr}` holes. Use `"""` blocks for several lines.
- **Elements**: `hyper.div([hyper.t("Hi")], cls: "card", id: "x")`. Attributes without a named field go in `extra: [("data-x", "1")]`. `hyper.el` makes any other element.
- **`hyper.respond(req, body, { b => layout(b) })`** sends only `body` to htmx and the whole layout to a browser. Boosted links and history restores get the whole page.
- **`hyper.document(title, head, body)`** is a complete HTML page.
- **`hyper.query(req, "q")`** and **`hyper.form_value(req, "name")`** read one value.
- **`hyper.cdn.htmx()`** is the htmx script tag, at a pinned version.

Routing, static files, cookies and SSE come from Blood's own [`http`](https://github.com/anomalyco/blood/tree/HEAD/pkg/http) package.

## Live reload

Two lines in `main` turn it on:

```rust
pub fn main() fails { std.sys.IoError, http.RouteConflict } {
    provide { std.sys.Host, Site, hyper.dev.Reload } {
        if hyper.dev.run("myapp.main") { return }
        http.serve(8099)?
    }
}
```

```sh
blood run -- dev   # rebuilds, restarts and refreshes the page when you save
blood run          # just runs the app
```

If a build fails, the errors appear in the terminal and the last working version keeps running. State held in memory is lost on each restart.

It watches Blood source, HTML, CSS, JavaScript, Markdown, SVG, TOML and YAML in the current folder. To watch others, pass them too: `hyper.dev.run("myapp.main", ["../shared"])`. Without `dev`, both lines do nothing, so they can stay in place in production.

## Styling

Hyperblood has no CSS or UI components and doesn't favour any. To use a framework, put its tags in the page's `head`:

```rust
let head: Vec<hyper.Html> = [
    hyper.cdn.htmx(),
    hyper.html"<link rel='stylesheet' href='https://cdn.jsdelivr.net/npm/basecoat-css@1.5.2/dist/basecoat.cdn.min.css'>",
]
hyper.document("My page", head, body)
```

## Escaping

Holes are escaped for where they sit. If no value is safe there, the page shows `hyper-blocked` instead.

| Hole | Text | Markup (`Html`) |
|---|---|---|
| Page text | Escaped | Written as it is |
| Quoted attribute | Escaped | Blocked |
| URL attribute, such as `href` or `hx-get` | Relative, `http:`, `https:` and `mailto:` only | Blocked |
| `on*`, `hx-on*`, `srcdoc`, unquoted attributes, inside a tag, comments | Blocked | Blocked |
| `<script>` and `<style>` | Blocked | Blocked |

- `hyper.raw(s)` trusts `s` as markup. `hyper.code(s)` trusts it as the body of a `<script>` or `<style>`. Never pass either one user input.
- `hyper.flag("selected", yes)` writes an attribute that has no value.
- Text in `style` attributes and in attributes that htmx or other scripts evaluate, such as `hx-vals='js:...'`, is escaped as HTML but not checked as code.
- Mistyped tags aren't caught.

## Install

The repository is `hyperblood`; the package and its prefix are `hyper`. In a project made with `blood new myapp`, set `package.blood` to:

```rust
Package {
    name: "myapp"
    entry: "myapp.main"
    toolchain: "0.0.19"
    deps: [
        Dep { name: "hyper", source: .Git { url: "https://github.com/rian-dolphin/hyperblood.git", branch: "main" }, caps: [.Clock, .Env, .Fs, .Net, .Process, .Random, .Scheduler, .Stdio] }
        Dep { name: "http", source: .Blood, caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler] }
    ]
    grants: [
        Grant { via: ["http", "schedule"], caps: [.Clock] }
        Grant { via: ["http", "tls"], caps: [.Fs] }
        Grant { via: ["http", "tls.io"], caps: [.Fs, .Net] }
    ]
}
```

Then run `blood pkg lock`. The `caps` and `grants` lines are your approval for what the packages may access; an HTTP server needs them. There are no imports: write `hyper.` in front of Hyperblood's names.

## Development

```sh
blood pkg fetch  # once per clone
blood check && blood test && blood lint
```

- `src/html/`: the `hyper.html"..."` literal and element functions
- `src/page/`: whole documents and the htmx tag
- `src/http/`: responses and request values
- `src/dev/`: live reload
- `examples/site/`: a small app that uses the library

Every file under `src/` declares `namespace hyper`, so moving one doesn't change the public API. Changes are listed in [CHANGELOG.md](CHANGELOG.md).

## Not here yet

Typed page routes and sessions.

## Credits

Hyperblood is inspired by [FastHTML](https://fastht.ml) by Jeremy Howard and Answer.AI, and by [htmx](https://htmx.org). It is an independent project and isn't affiliated with either.

## Licence

[MIT](LICENSE)
