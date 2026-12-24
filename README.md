# Hyperblood

[![CI](https://github.com/rian-dolphin/hyperblood/actions/workflows/ci.yml/badge.svg)](https://github.com/rian-dolphin/hyperblood/actions/workflows/ci.yml)

HTML-first web apps in [Blood](https://github.com/anomalyco/blood): render on the server, swap fragments with [htmx](https://htmx.org), add JavaScript only where you want it.

> [!WARNING]
> Experimental. Blood is pre-alpha and changes without backward compatibility. This version is for Blood **0.0.22**.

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
- **`hyper.redirect(req, url)`** moves the browser on after a form, with or without htmx.
- **`hyper.cdn.htmx()`** is the htmx script tag, at a pinned version.

Static files and cookies come from Blood's own [`http`](https://github.com/anomalyco/blood/tree/HEAD/pkg/http) package.

## Pages and routes

One function lists the app's pages, each path beside the function that answers it:

```rust
layer Site: hyper.Pages needs { Db } {
    fn routes(mut r: hyper.Routes) {
        r.get("/", home)               // fn home(req: http.Request) -> hyper.Html
        r.get("/about/{who}", about)   // fn about(who: str) -> hyper.Html
        r.at(show_post)                // its address is a type, see below
        r.mount("/docs") { r => docs_routes(mut r) }

        r.guard("signed in", { req => signed_in(req) }) { r =>
            r.get("/dashboard", dashboard)
        }
    }
}
```

- **A page function** takes the request, the one value in its path, or both as a pair: `(http.Request, str)`. It returns `hyper.Html`, an `http.Response`, or an `Option` of either, where `.None` shows the 404 page.
- **Order doesn't matter.** Fixed paths beat values, and two pages at one address stop the app from starting.
- **`mount`** puts a prefix in front of a group. Split a big app by giving each part its own function.
- **`guard`** runs a check before every page in its group. The check returns `.None` to let the request through, or a response to send instead.
- **`fn missing(req, status)`** in the same layer is the app's page for 404, 405 and 400.
- Catch-alls are `/files/*rest`, and a value can have text around it: `/icon{size}.png`.

### Addresses as types

For a page with several values, or one you link to, give its address a type:

```rust
@derive(hyper.Path)
@hyper.Path(at: "/blog/{slug}")
struct PostAt { slug: str, page: Option<u64> }

fn show_post(req: http.Request, at: PostAt) -> Option<hyper.Html> needs { Db } { ... }

PostAt { slug: "hello", page: .Some(2) }.url()   // "/blog/hello?page=2"
```

Fields named in the path come from the path, and the rest from the query string. A name in the path with no matching field doesn't compile. `at` is always the whole path, even inside a `mount`.

### Forms

```rust
@derive(hyper.Form)
struct NewPost { title: str, year: Option<u64> }

fn create(req: http.Request) -> http.Response needs { Db } {
    let form = hyper.read_form(req)
    let .Some(post) = form.into<NewPost>() else { return new_post_page(req, form) }
    hyper.redirect(req, PostAt { slug: Db.add(post), page: .None }.url())
}
```

`form.error("year")` and `form.value("year")` give the message and what was typed, to show the form again. `form.fail("title", "Too long")` adds your own message. File uploads aren't supported yet.

### Live updates

A browser follows a named channel, and any page can publish to it:

```rust
r.live("/chat/{id}/updates", updates)

fn updates(id: u64) -> hyper.Follow { hyper.follow("chat-$id") }

fn say(req: http.Request) -> hyper.Html needs { hyper.Channels } {
    let _ = hyper.publish("chat-42", hyper.html"<p>Hi</p>")
    ...
}
```

On the page, use htmx's [SSE extension](https://htmx.org/extensions/sse/):

```html
<div hx-ext="sse" sse-connect="/chat/42/updates">
  <div sse-swap="message" hx-swap="beforeend"></div>
</div>
```

- **An open browser costs memory, not a thread**, so thousands can follow at once.
- **Channels remember their latest events** (up to 2,000, or 512 KB). A browser that drops out reconnects and gets what it missed.
- **`hyper.follow("reply-7").from_start()`** sends everything remembered first. Use it for a reply that is still being written, so a reloaded page picks up where it was.
- **`hyper.publish(channel, html, "done")`** names the event, for `sse-swap="done"` or `sse-close="done"`.
- **A `missed` event** means the channel no longer remembers everything the browser needs, after a long gap or a restart. Load the content again: `hx-get="/chat/42" hx-trigger="sse:missed"`.
- **Check who is asking.** `updates` can return an `Option<hyper.Follow>`, where `.None` shows the 404 page, or put it inside a `guard`.
- **Save anything that matters** before publishing it. Channels live in one process's memory, and are forgotten after 5 quiet minutes.

### Background jobs

A page can start work and answer without waiting for it:

```rust
@derive(std.Json, hyper.Job)
struct WriteReply { chat: u64, prompt: str }

fn write_reply(job: WriteReply) needs { Ai, Db, hyper.Channels } {
    // publish each piece to "chat-${job.chat}" as it arrives, then save the whole reply
}

fn send(req: http.Request) -> hyper.Html needs { hyper.Background } {
    match hyper.start_once("chat-42", WriteReply { chat: 42, prompt: hyper.form_value(req, "prompt") }) {
        .Yes => ...
        .AlreadyRunning => ...
        .Full | .NotListed => ...
    }
}
```

List each job in the same layer as the pages: `fn jobs(mut j: hyper.Jobs) { j.on(write_reply) }`.

- **`hyper.start_once(key, job)`** does nothing if a job with that key is still waiting or running, so a double click can't start two. `hyper.start(job)` has no such check.
- **`hyper.running(key)`** says whether to show a reply in progress or the saved one.
- **Up to 32 jobs run at once** (`hyper.ServeOptions`), each on its own thread, and 1,000 can wait.
- **Jobs live in memory.** On Ctrl-C or SIGTERM, running jobs get 7 seconds to finish and waiting ones are dropped. A crash loses both, so save progress that matters.
- **In tests**, provide `hyper.Background.Live` and call `hyper.run_jobs()`: once to begin with, and again to run what has been started.

### Serving

```rust
pub fn main() fails { std.sys.IoError, http.RouteConflict, http.WorkerLimitExceeded } {
    provide { std.sys.Host, std.tasks.PoolTasks, hyper.Live, Site } {
        if hyper.dev.run("myapp.main") { return }
        hyper.serve(8099)?
    }
}
```

`hyper.Live` carries channels and background jobs. Pages run on 16 worker threads, and up to 10,000 browsers can be connected; `hyper.ServeOptions` changes both. A slow page holds up others only once every worker is busy. Because pages run at the same time, the services they use must be `shareable`.

### When it crashes

A Blood trap, such as an index past the end of a list, ends the whole process, not just the request. So `hyper.serve` runs your app under a small parent process that starts it again at once. The log says which function and line crashed.

A crash still drops every open request, live connection and running job, so avoid them where input comes from a person:

- `v.get(i)` or `v.get_view(i)` instead of `v[i]`
- `a.checked_sub(b)` where the result could go below zero, such as `(page - 1) * 20` for page 0, and `checked_add` or `checked_mul` for numbers people send
- a check before dividing

Worth knowing:

- **The request that crashed is never sent again**, so a payment can't run twice.
- **If the app can't start at all**, for example because the port is taken, it exits with an error and leaves the rest to your host. If it worked before, it keeps trying, up to 5 seconds apart.
- **`main` runs in both processes** up to `hyper.serve`. If it opens something only one process may hold, call `if hyper.supervise() { return }` first.
- **To leave restarts to your host**, pass `hyper.ServeOptions { restart: false }`. Check how often it will retry: some give up after a few crashes.
- Under `blood run -- dev`, a crash waits for your next edit instead.

### Testing

`provide { Site, hyper.App }` lets a test call pages with `http.call(.Get, "/")`. `assert hyper.route_problem() == ""` checks the whole list, and `hyper.list_routes()` gives each page with its guards, to test that nothing private was left open.

## Live reload

`hyper.dev.run` in `main`, as above, turns it on:

```sh
blood run -- dev   # rebuilds, restarts and refreshes the page when you save
blood run          # just runs the app
```

If a build fails, the errors appear in the terminal and the last working version keeps running. State held in memory is lost on each restart.

It watches Blood source, HTML, CSS, JavaScript, Markdown, SVG, TOML and YAML in the current folder. To watch others, pass them too: `hyper.dev.run("myapp.main", ["../shared"])`. Without `dev` it does nothing, so it can stay in place in production.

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
    toolchain: "0.0.22"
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
- `src/routing/`: the page list, typed addresses, channels, jobs and the server
- `src/http/`: responses, request values and forms
- `src/dev/`: live reload
- `tests/restarts/`: an app that crashes on request, and a script that checks it comes back
- `examples/site/`: a small app that uses the library

Every file under `src/` declares `namespace hyper`, so moving one doesn't change the public API. Changes are listed in [CHANGELOG.md](CHANGELOG.md).

## Not here yet

Sessions and file uploads.

## Credits

Hyperblood is inspired by [FastHTML](https://fastht.ml) by Jeremy Howard and Answer.AI, and by [htmx](https://htmx.org). It is an independent project and isn't affiliated with either.

## Licence

[MIT](LICENSE)
