# Redtag

[![CI](https://github.com/rian-dolphin/redtag/actions/workflows/ci.yml/badge.svg)](https://github.com/rian-dolphin/redtag/actions/workflows/ci.yml)

HTML-first web apps in [Blood](https://github.com/anomalyco/blood): render on the server, swap fragments with [htmx](https://htmx.org), add JavaScript only where you want it.

> [!WARNING]
> Experimental. Blood is pre-alpha and changes without backward compatibility. This version is for Blood **0.0.28**.

```rust
fn post_list(posts: Vec<Post>) -> redtag.Html {
    let items = posts.map { p => redtag.html"<li><a href='/blog/${p.slug}'>${p.title}</a></li>" }
    redtag.html"<ul id='post-list'>$items</ul>"
}
```

## Try the example

```sh
git clone https://github.com/rian-dolphin/redtag.git
cd redtag
blood pkg fetch  # once, to download the packages it uses
cd examples/site
blood run -- dev   # http://localhost:8099
```

It has a home page, htmx search and Markdown posts, styled with Tailwind and Basecoat from a CDN.

## What you get

- **`redtag.html"..."`** writes HTML with `$name` and `${expr}` holes. Use `"""` blocks for several lines.
- **Elements**: `redtag.div([redtag.t("Hi")], cls: "card", id: "x")`. Attributes without a named field go in `extra: [("data-x", "1")]`. `redtag.el` makes any other element.
- **`redtag.respond(req, body, { b => layout(b) })`** sends only `body` to htmx and the whole layout to a browser. Boosted links and history restores get the whole page.
- **`redtag.document(title, head, body)`** is a complete HTML page. It tells htmx not to keep copies of pages in the browser, which Back would show even after signing out. For a public site, `htmx_history: true` allows them.
- **`redtag.query(req, "q")`** and **`redtag.form_value(req, "name")`** read one value.
- **`redtag.redirect(req, url)`** moves the browser on after a form, with or without htmx.
- **`redtag.cdn.htmx()`** is the htmx script tag, at a pinned version.

Static files and cookies come from Blood's own [`http`](https://github.com/anomalyco/blood/tree/HEAD/pkg/http) package.

## Pages and routes

One function lists the app's pages, each path beside the function that answers it:

```rust
layer Site: redtag.Pages needs { Db } {
    fn routes(mut r: redtag.Routes) {
        r.get("/", home)               // fn home(req: http.Request) -> redtag.Html
        r.get("/about/{who}", about)   // fn about(who: str) -> redtag.Html
        r.at(show_post)                // its address is a type, see below
        r.mount("/docs") { r => docs_routes(mut r) }

        r.guard("signed in", { req => signed_in(req) }) { r =>
            r.get("/dashboard", dashboard)
        }
    }
}
```

- **A page function** takes the request, the one value in its path, or both as a pair: `(http.Request, str)`. It returns `redtag.Html`, an `http.Response`, or an `Option` of either, where `.None` shows the 404 page.
- **Order doesn't matter.** Fixed paths beat values, and two pages at one address stop the app from starting.
- **`mount`** puts a prefix in front of a group. Split a big app by giving each part its own function.
- **`guard`** runs a check before every page in its group. The check returns `.None` to let the request through, or a response to send instead.
- **`fn missing(req, status)`** in the same layer is the app's page for 404, 405 and 400.
- Catch-alls are `/files/*rest`, and a value can have text around it: `/icon{size}.png`.

### Addresses as types

For a page with several values, or one you link to, give its address a type:

```rust
@derive(redtag.Path)
@redtag.Path(at: "/blog/{slug}")
struct PostAt { slug: str, page: Option<u64> }

fn show_post(req: http.Request, at: PostAt) -> Option<redtag.Html> needs { Db } { ... }

PostAt { slug: "hello", page: .Some(2) }.url()   // "/blog/hello?page=2"
```

Fields named in the path come from the path, and the rest from the query string. A name in the path with no matching field doesn't compile. `at` is always the whole path, even inside a `mount`.

### Forms

```rust
@derive(redtag.Form)
struct NewPost { title: str, year: Option<u64> }

fn create(req: http.Request) -> http.Response needs { Db } {
    let form = redtag.read_form(req)
    let .Some(post) = form.into<NewPost>() else { return new_post_page(req, form) }
    redtag.redirect(req, PostAt { slug: Db.add(post), page: .None }.url())
}
```

`form.error("year")` and `form.value("year")` give the message and what was typed, to show the form again. `form.fail("title", "Too long")` adds your own message. File uploads aren't supported yet.

### Signing in

```rust
fn login(req: http.Request) -> http.Response needs { Db, redtag.Sessions } {
    let form = redtag.read_form(req)
    let .Some(user) = Db.check_password(form.value("email"), form.value("password")) else { return login_page(req) }
    redtag.sign_in(req, redtag.redirect(req, "/"), "${user.id}")
}

fn must_sign_in(req: http.Request) -> Option<http.Response> needs { Db, redtag.Sessions } {
    if Db.active_user(redtag.signed_in(req) ?? "") is .Some(_) { .None } else { .Some(redtag.redirect(req, "/login")) }
}

r.post("/login", login)
r.post("/logout") { req => redtag.sign_out(req, redtag.redirect(req, "/")) }
r.guard("signed in", must_sign_in) { r => r.get("/account", account) }
```

Say where to keep sessions in `main`, before your pages: `redtag.Sessions.Folder("sessions", redtag.SessionOptions {})`. They are small files in a private folder, so people stay signed in when the app restarts. Add the folder to `.gitignore`. For a database, write your own `redtag.Sessions` layer.

- **The cookie holds only a random id**, and the folder only its hash. Signing out ends the session itself, so a copied cookie stops working.
- **`who` is a permanent id**, such as a user's number. Don't use a name or email they typed: "Ada" and "ada" would be two people.
- **`redtag.sign_out_everywhere(who)`** ends their sessions on every device. Call it after a password change, and when you disable or delete an account.
- **Sign out with `r.post`**, never `r.get`: any website can send someone to a `GET` address.
- **`redtag.set_session_value`**, `session_value` and `take_session_value` keep small values. Taking one removes it, for messages such as "Saved". For a message after signing in, use `sign_in(req, res, id, values: [("note", "Welcome")])`.
- **Sessions last** 14 days without a visit (an open live page counts as one) and 30 days at most (`redtag.SessionOptions`). There is no session until someone signs in.
- **Pages for someone signed in aren't cached**, unless they set their own `Cache-Control`.
- **Safari** doesn't accept the cookie on `http://localhost`. Use another browser, or set `secure: false` on your own machine only.

Redtag doesn't hash passwords or limit login attempts, so your app must do both. Checking a password takes a moment: read `redtag.sign_in_round(who)` first and pass it on with `sign_in(req, res, id, round: .Some(round))`, so a login with the old password doesn't count if the password changes meanwhile.

#### Requests from other websites

Another website can't submit a form or send any other change to your app: the answer is 403, signed in or not. Programs that aren't browsers can. If a sign-in or payment service posts back through the browser, allow that one address and check there who is asking:

```rust
fn open_to_other_sites(req: http.Request) -> bool { req.path() == b"/auth/callback" }
```

`GET` pages aren't checked, so they must never change anything. If you run behind a proxy, have it pass on the real host (nginx: `proxy_set_header Host $host`), or some older browsers will be refused.

### Live updates

A browser follows a named channel, and any page can publish to it:

```rust
r.live("/chat/{id}/updates", updates)

fn updates(input: (http.Request, u64)) -> Option<redtag.Follow> needs { redtag.Sessions, Db } {
    let (req, id) = input
    if Db.can_read(redtag.signed_in(req) ?? "", id) { .Some(redtag.follow("chat-$id")) } else { .None }
}

fn say(req: http.Request) -> redtag.Html needs { redtag.Channels } {
    let _ = redtag.publish("chat-42", redtag.html"<p>Hi</p>")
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
- **`redtag.follow("reply-7").from_start()`** sends everything remembered first. Use it for a reply that is still being written, so a reloaded page picks up where it was.
- **`redtag.publish(channel, html, "done")`** names the event, for `sse-swap="done"` or `sse-close="done"`.
- **A `missed` event** means the channel no longer remembers everything the browser needs, after a long gap or a restart. Load the content again: `hx-get="/chat/42" hx-trigger="sse:missed"`.
- **Check who is asking**, as above: `.None` shows the 404 page. For a channel anyone may hear, return a plain `redtag.Follow`. `updates` runs again every 15 seconds while a browser is connected, so keep it quick (no answer for a minute counts as no) and don't change anything in it. Once it says no, because someone signed out or lost access, the browser gets an `ended` event and nothing more. Load the content again on that too: `hx-trigger="sse:missed, sse:ended"`. The page then decides whether to show it or ask them to sign in.
- **Save anything that matters** before publishing it. Channels live in one process's memory, and are forgotten after 5 quiet minutes.

### Background jobs

A page can start work and answer without waiting for it:

```rust
@derive(std.Json, redtag.Job)
struct WriteReply { chat: u64, prompt: str }

fn write_reply(job: WriteReply) needs { Ai, Db, redtag.Channels } {
    // publish each piece to "chat-${job.chat}" as it arrives, then save the whole reply
}

fn send(req: http.Request) -> redtag.Html needs { redtag.Background } {
    match redtag.start_once("chat-42", WriteReply { chat: 42, prompt: redtag.form_value(req, "prompt") }) {
        .Yes => ...
        .AlreadyRunning => ...
        .Full | .NotListed => ...
    }
}
```

List each job in the same layer as the pages: `fn jobs(mut j: redtag.Jobs) { j.on(write_reply) }`.

- **`redtag.start_once(key, job)`** does nothing if a job with that key is still waiting or running, so a double click can't start two. `redtag.start(job)` has no such check.
- **`redtag.running(key)`** says whether to show a reply in progress or the saved one.
- **Up to 32 jobs run at once** (`redtag.ServeOptions`), each on its own thread, and 1,000 can wait.
- **Jobs live in memory.** On Ctrl-C or SIGTERM, running jobs get 7 seconds to finish and waiting ones are dropped. A crash loses both, so save progress that matters.
- **In tests**, provide `redtag.Background.Live` and call `redtag.run_jobs()`: once to begin with, and again to run what has been started.

### Serving

```rust
pub fn main() fails { std.sys.IoError, http.RouteConflict, http.WorkerLimitExceeded } {
    provide { std.sys.Host, std.tasks.PoolTasks, redtag.Live, Site } {
        if redtag.dev.run("myapp.main") { return }
        redtag.serve(8099)?
    }
}
```

`redtag.Live` carries channels and background jobs. Pages run on 16 worker threads, and up to 10,000 browsers can be connected; `redtag.ServeOptions` changes both. A slow page holds up others only once every worker is busy. Because pages run at the same time, the services they use must be `shareable`.

### When it crashes

A Blood trap, such as an index past the end of a list, ends the whole process, not just the request. So `redtag.serve` runs your app under a small parent process that starts it again at once. The log says which function and line crashed.

A crash still drops every open request, live connection and running job, so avoid them where input comes from a person:

- `v.get(i)` or `v.get_view(i)` instead of `v[i]`
- `a.checked_sub(b)` where the result could go below zero, such as `(page - 1) * 20` for page 0, and `checked_add` or `checked_mul` for numbers people send
- a check before dividing

Worth knowing:

- **The request that crashed is never sent again**, so a payment can't run twice.
- **If the app can't start at all**, for example because the port is taken, it says why, exits with an error and leaves the rest to your host. If it worked before, it keeps trying, up to 5 seconds apart.
- **`main` runs in both processes** up to `redtag.serve`. If it opens something only one process may hold, call `if redtag.supervise() { return }` first.
- **To leave restarts to your host**, pass `redtag.ServeOptions { restart: false }`. Check how often it will retry: some give up after a few crashes.
- Under `blood run -- dev`, a crash waits for your next edit instead.

### Testing

`provide { Site, redtag.App }` lets a test call pages with `http.call(.Get, "/")`. `assert redtag.route_problem() == ""` checks the whole list, and `redtag.list_routes()` gives each page with its guards, to test that nothing private was left open.

## Live reload

`redtag.dev.run` in `main`, as above, turns it on:

```sh
blood run -- dev   # rebuilds, restarts and refreshes the page when you save
blood run          # just runs the app
```

If a build fails, the errors appear in the terminal and the last working version keeps running. State held in memory is lost on each restart.

It watches Blood source, HTML, CSS, JavaScript, Markdown, SVG, TOML and YAML in the current folder. To watch others, pass them too: `redtag.dev.run("myapp.main", ["../shared"])`. Without `dev` it does nothing, so it can stay in place in production.

## Styling

Redtag has no CSS or UI components and doesn't favour any. To use a framework, put its tags in the page's `head`:

```rust
let head: Vec<redtag.Html> = [
    redtag.cdn.htmx(),
    redtag.html"<link rel='stylesheet' href='https://cdn.jsdelivr.net/npm/basecoat-css@1.5.2/dist/basecoat.cdn.min.css'>",
]
redtag.document("My page", head, body)
```

## Escaping

Holes are escaped for where they sit, by Blood's own [`html`](https://github.com/anomalyco/blood/tree/HEAD/pkg/html) package. If no value is safe there, the value is left out and a comment in the page source says so. `<p onclick='$v'>` becomes `<p onclick=''><!-- redtag-blocked: no value can go in event-attr -->`.

| Hole | Text or number | Markup (`Html`) |
|---|---|---|
| Page text, including in `<svg>`, `<select>` and `<template>` | Escaped | Written as it is |
| `<title>` and `<textarea>` | Escaped | Left out |
| Attribute | Escaped | Left out |
| URL attribute, such as `href` or `src` | Relative, `http:`, `https:`, `mailto:` and `tel:` only; others become `about:invalid` | Left out |
| Inside quotes in a `<script>` or `<style>` | Escaped | Left out |
| `style` and `srcset` attributes, elsewhere in a `<script>` or `<style>` | Left out, see below | Left out |
| `on*`, `hx-on*`, `@click`, inside a tag, comments | Left out | Left out |

- **CSS values** need a type: `style='width: ${html.Css.Value.percent(40.0)}'`. There are others, such as `html.Css.Value.rgb`, and `html.Srcset` for `srcset`.
- **Data for a script**: `<script>const user = ${html.json(user)}</script>`.
- `redtag.raw(s)` trusts `s` as markup. `redtag.css(s)` and `redtag.js(s)` trust it as the body of a `<style>` or `<script>`. Never pass any of them user input.
- `redtag.flag("selected", yes)` writes an attribute that has no value.
- **Finish what you open.** A piece of HTML that ends inside a tag, comment, `<script>`, `<style>`, `<svg>`, `<select>`, `<template>`, `<textarea>` or `<title>` is replaced with `redtag-blocked: broken HTML`. Other elements can be closed in a later piece.
- Mistyped tags aren't caught.

**Take care with htmx attributes.** htmx runs some values as code, and Redtag only escapes them as text. Never put user input in `hx-trigger`, or at the start of `hx-vals` or `hx-headers`, where `js:` would run. Addresses in `hx-get` and the like aren't checked either: htmx refuses other sites by default, so leave its `selfRequestsOnly` setting on.

## Install

In a project made with `blood new myapp`, set `package.blood` to:

```rust
Package {
    name: "myapp"
    entry: "myapp.main"
    toolchain: "0.0.28"
    deps: [
        Dep { name: "redtag", source: .Git { url: "https://github.com/rian-dolphin/redtag.git", branch: "main" }, caps: [.Clock, .Env, .Fs, .Net, .Process, .Random, .Scheduler, .Stdio] }
        Dep { name: "http", source: .Blood, caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler] }
        Dep { name: "html", source: .Blood, caps: [] }
    ]
    grants: [
        Grant { source: .Blood, via: ["http", "schedule"], caps: [.Clock] }
        Grant { source: .Blood, via: ["http", "tls"], caps: [.Fs] }
        Grant { source: .Blood, via: ["http", "tls.io"], caps: [.Fs, .Net] }
    ]
}
```

Then run `blood pkg lock`. The `caps` and `grants` lines are your approval for what the packages may access; an HTTP server needs them. There are no imports: write `redtag.` in front of Redtag's names. `http.` and `html.`, as in `html.json(user)`, are Blood's own packages. List each one you use in `deps`, even though Redtag uses it too.

## Development

```sh
blood pkg fetch  # once per clone
blood check && blood test && blood lint
```

- `src/html/`: the `redtag.html"..."` literal and element functions
- `src/page/`: whole documents and the htmx tag
- `src/routing/`: the page list, typed addresses, channels, jobs and the server
- `src/http/`: responses, request values and forms
- `src/dev/`: live reload
- `tests/restarts/`: an app that crashes on request, and a script that checks it comes back
- `examples/site/`: a small app that uses the library

Every file under `src/` declares `namespace redtag`, so moving one doesn't change the public API. Changes are listed in [CHANGELOG.md](CHANGELOG.md).

## Not here yet

File uploads, and sessions for people who aren't signed in.

## Credits

Redtag is inspired by [FastHTML](https://fastht.ml) by Jeremy Howard and Answer.AI, and by [htmx](https://htmx.org). It is an independent project and isn't affiliated with either.

## Licence

[MIT](LICENSE)
