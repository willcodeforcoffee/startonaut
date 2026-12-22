# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Startonaut is a Rails 8 bookmark manager / personal start page: bookmarks with automatic favicon
downloading, tag management, RSS/Atom feed reading, and Netscape bookmark import/export. SQLite is used for everything
(dev/test/production), via the Solid* stack (solid_cache, solid_queue, solid_cable).

## Development Commands

Ruby/Node versions are pinned via `mise.toml` (Ruby 4.0.10, Node 24); env vars load from `.env`
(copy from `.env.example` first — see README for details).

```bash
bin/dev                            # Starts Rails, Tailwind watcher, and job processor (via overmind, Procfile.dev), port 6250
bin/rails server                   # Rails server alone
bin/rails tailwindcss:watch        # Tailwind watcher alone
bin/jobs                           # Background job processor (Solid Queue) alone
```

In development, requests are force-redirected to `startonaut.localhost:6250` (see
`ApplicationController#ensure_development_host`) — use that host, not `localhost`.

### Testing

RSpec + FactoryBot.

```bash
bundle exec rspec                        # Full suite
bundle exec rspec spec/models/bookmark_spec.rb          # Single file
bundle exec rspec spec/models/bookmark_spec.rb:42        # Single example at line 42
bin/rails db:test:prepare spec          # What CI runs
```

Request and view specs get `sign_in_as(user)` / `sign_out` from `spec/support/authentication_support.rb`.

### Linting / Static Analysis

```bash
bin/rubocop         # Omakase Ruby style (rubocop-rails-omakase)
bin/brakeman         # Security static analysis
bin/importmap audit  # JS dependency audit (also run in CI)
```

### Deployment (Kamal)

Deploy config is generated (not committed) from `.env` values via a rake task, to keep the project
self-hostable:

```bash
bin/rails deploy:generate_config    # Generates config/deploy.yml from .env
bin/rails deploy:show_env_vars      # Show which env vars will be used
```

## Architecture

### Authentication

Session-based, cookie-signed (not Devise). `Authentication` concern (`app/controllers/concerns/authentication.rb`)
is included in `ApplicationController` and requires authentication on every action by default.
- `Current.session` holds the current session (thread-safe, via `ActiveSupport::CurrentAttributes`);
  `Current.user` delegates to it. Scope queries through `Current.user` (e.g. `Current.user.bookmarks.find`).
- Use `allow_unauthenticated_access(**options)` (class method) in a controller to skip the
  `require_authentication` before_action, e.g. for sign-in/registration pages.
- `start_new_session_for(user)` / `terminate_session` create/destroy `Session` records tied to
  `cookies.signed.permanent[:session_id]`. Sign-in also stamps `users.last_signed_in_at` (sessions are
  deleted on logout, so they can't be used as login history).
- Admins: `users.admin` boolean, granted only via `bin/rails admin:grant[email]` / `admin:revoke[email]` (`admin:list` shows current admins)
  (never permit it in controller params). Controllers under `app/controllers/admin/` inherit
  `Admin::BaseController`, which responds 404 to non-admins.

### Core Models

```ruby
User -> has_many :bookmarks, :sessions, :tags, :pages
Bookmark -> belongs_to :user; has_and_belongs_to_many :tags; has_many :feed_articles
Tag -> belongs_to :user; has_and_belongs_to_many :bookmarks
FeedArticle -> belongs_to :bookmark  (unique guid per bookmark)
Page -> belongs_to :user; has_many :widgets
Widget (STI: TagWidget, TodayWidget, FeedWidget) -> belongs_to :page; belongs_to :tag (TagWidget/FeedWidget)
WidgetTag -> belongs_to :widget, :tag  (an extra tag of a widget, with a logical operator)
```

- `Bookmark#tag_list=` accepts a comma-separated string, splitting/downcasing/`find_or_create_by`-ing
  tags scoped to the bookmark's user; `#tag_list` / `#tag_list_no_spaces` return the joined string
  back for form editing.
- `Bookmark` normalizes `url`/`feed_url` (strip + downcase) and validates URL format via
  `URI::DEFAULT_PARSER.make_regexp`.
- `Tag` defines `USER_DEFAULT_TAGS` (read later + each day of the week); new users get these
  auto-created asynchronously via `CreateDefaultUserTagsJob` (triggered from `User#after_create`).
- `User#timezone` (an IANA zone name, e.g. `"America/New_York"`, default `"UTC"`) is set on the Account
  page (`/account`, `AccountController`). `User#time_zone` returns the matching
  `ActiveSupport::TimeZone`, and `User#todays_tag_name` returns the current day name (e.g. `"monday"`)
  in that zone — it is used by `PagesController` to pick the active day tag. `Tag.todays_name(time_zone)`
  and the `Tag.today_tag` scope accept an optional time zone (defaulting to the current user's).
- `Bookmark#after_create` enqueues `DownloadFaviconsJob` to fetch favicon/apple-touch-icon
  asynchronously (stored via ActiveStorage as `bookmark.icon` / `bookmark.apple_touch_icon`).

### Custom Pages

Users build their own pages from widgets, shown at `/pages/:segment` (`pages#show`) and managed at
`/settings/pages` (`Settings::PagesController`, `Settings::WidgetsController`).
- `Page#segment` defaults to the name via `Page.segment_for`; `page_segment_controller.js` previews the
  same rule, so change both together. Build links with `page_path(page.segment)`, not `page_path(page)`.
- `Page#home` marks the page `/` redirects to (at most one per user); without one, users land on the
  built-in Start Page (`pages#index`).
- To add a widget, subclass `Widget` with a `#tag_name`, add it to `Widget::TYPES` (which fills the
  editor's "Add widget" type dropdown, labelled by `model_name.human`), and add its settings row to
  `settings/pages/_widgets.html.erb`. Override `self.tagged?` to `true` if it shows one of the user's
  tags: it then starts on the user's first tag and must keep one of theirs.
- A widget's bookmarks are those with its tag (`#primary_tag_id`; today's tag for `TodayWidget`), combined
  **left to right** with its `widget_tags` via AND/OR/NAND/NOR/XOR/XNOR (`WidgetTag::OPERATORS`, built
  into one SQL condition of `EXISTS` subqueries): `a AND b OR c` is `(a AND b) OR c`, which `Widget#title`
  spells out. Extra tags are edited via nested attributes in each widget's editor
  (`extra_tags_controller.js`), at most `Widget::MAX_EXTRA_TAGS`.
- `FeedWidget` shows the feed articles of its tag's bookmarks, `per_page` (1–50, default 10) at a time.
  More pages load into nested Turbo Frames from `widget_feed_articles#index` (`/widgets/:id/feed_articles`)
  via a "Load more" link, using the same cursor paging as the Feed page (`FeedArticle.page_before`).
- Widgets are reordered with buttons or by dragging (SortableJS, vendored in `vendor/javascript`).

### Feed Reader

A bookmark with a `feed_url` is polled for RSS/Atom articles:
- `config/recurring.yml` schedules `ScanFeedsJob` every 4 hours (Solid Queue recurring tasks), which
  enqueues `FetchFeedArticlesJob` per `Bookmark.with_active_feed`.
- `FetchFeedArticlesJob` → `FeedParserService` (→ `DownloadFeedService` → `DownloadWebpageService`,
  with RSS/Atom `Accept` headers) normalizes RSS and Atom into hashes, then stores `FeedArticle`s
  idempotently via `find_or_create_by(guid:)`.
- Failure tracking lives on `Bookmark` (`feed_status`, `feed_failure_count`, `feed_error_message`, ...):
  after `MAX_FEED_FAILURES` (3) consecutive failures `feed_status` becomes `"error"` and the feed stops
  being scanned until `bookmarks#retry_feed` (or changing `feed_url`) resets it.

### Feature Flags

`FeatureFlag` (`app/models/feature_flag.rb`) is backed by the `feature_flags` table and toggled by
admins at `/admin/feature_flags`. A stored row wins; with no row the flag falls back to its env var
(`FEATURE_FLAG_*`), so deployments that never touch the admin page behave as before. To add a flag, add
an entry to `FeatureFlag::DEFINITIONS` (description + env var); this generates `FeatureFlag.<name>?`
and a checkbox on the admin page.

### Services

`app/services/`, errors raised as `ServiceError` (base class in `service_error.rb`).
- `DownloadWebpageService` — HTTP fetch with error handling, used by favicon/import/feed logic.
  Wrapping services re-raise lower-level errors as their own `ServiceError` subclass.
- `FeedParserService` / `DownloadFeedService` — see Feed Reader above.
- `BookmarkHtmlParser` — extracts favicon/metadata from a fetched page.
- `NetscapeBookmarksImport` — parses Netscape-format bookmark export HTML; returns
  `[imported, duplicates, errors]` arrays for user-facing import feedback.

### Forms

`ThemedFormBuilder` (`app/helpers/themed_form_builder.rb`) is the app-wide default form builder
(set via `default_form_builder ThemedFormBuilder` in `ApplicationController`), providing
Tailwind-styled inputs/errors and submit button variants (`:primary`, `:danger`, `:secondary`).
Use it (implicitly, via `form_with`) rather than ad hoc markup for consistent styling.

### Frontend

Import maps (no bundler/Webpack/Vite) + Tailwind CSS + Hotwire (Turbo + Stimulus). Stimulus
controllers live in `app/javascript/controllers`.

### Notable Routes/Controllers

- `home#index` — unauthenticated landing; redirects signed-in users to their home page, or
  `pages#index` (the start page).
- `feed_articles#index` (all of a user's articles) and nested `bookmarks/:id/feed_articles`.
- `bookmarks#fetch_remote_bookmark` — server-side preview fetch when adding a bookmark by URL.
- `bookmarks_favicon_proxy` (nested under `bookmarks`) — serves/proxies cached favicon images.
- `tags#search` — tag autocomplete endpoint.
- `pages#search` — search across pages (bookmarks/tags).
- `account#index`/`account#update` — the Account page: time zone, plus links to bookmark import/export.
- `import_bookmarks` — Netscape HTML bookmark import flow.
- `export_bookmarks` — bookmark export flow.
