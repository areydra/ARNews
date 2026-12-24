# ARNews

ARNews is a native iOS news reader built with UIKit, Swift 6 strict concurrency, and classic VIPER. It reads NewsAPI data through a thin `URLSession` client and presents a four-screen navigation stack: categories, sources, articles, and an in-app WebView article detail screen.

> **API key required.** ARNews reads a local NewsAPI key from gitignored `Config.xcconfig` through `Info.plist` and sends it as `X-Api-Key`. The repository contains only `Config.example.xcconfig` with a placeholder. Never commit `Config.xcconfig`.

Scope is intentionally narrow. Saved articles, bookmarking, a tab bar, total read time, a local database, global state management, and a breaking news section are out of scope. The app has no analytics, no tracking, and no persistence beyond the system image cache.

## Contents

- [Quick start](#quick-start)
- [Screens and flow](#screens-and-flow)
- [Features](#features)
- [Flow recording](#flow-recording)
- [Architecture](#architecture)
  - [Stack](#stack)
  - [Project structure](#project-structure)
  - [VIPER responsibilities](#viper-responsibilities)
  - [Navigation and module wiring](#navigation-and-module-wiring)
  - [Search behavior](#search-behavior)
  - [Pagination and race handling](#pagination-and-race-handling)
  - [Skeleton loading](#skeleton-loading)
  - [Breadcrumb and top bars](#breadcrumb-and-top-bars)
  - [WebView loading lifecycle](#webview-loading-lifecycle)
  - [Error handling](#error-handling)
  - [Why these choices](#why-these-choices)
- [Data and API](#data-and-api)
  - [Endpoints](#endpoints)
  - [Category mapping](#category-mapping)
  - [Article cleanup and pagination](#article-cleanup-and-pagination)
  - [NewsAPI search behavior](#newsapi-search-behavior)
  - [Error responses](#error-responses)
- [Testing and quality](#testing-and-quality)
  - [Current status](#current-status)
  - [Manual verification checklist](#manual-verification-checklist)
  - [Planned automated tests](#planned-automated-tests)
- [Commands](#commands)
- [Security](#security)
- [Contributing](#contributing)

## Quick start

### Prerequisites

- macOS with Xcode supporting an iOS 17 or newer deployment target. The project was verified with Xcode 27.3 and an iOS 27.3 simulator.
- XcodeGen. Install with `brew install xcodegen`.
- A NewsAPI key from [newsapi.org](https://newsapi.org).
- No Node.js runtime, backend, or database is required.

### Configure the API key

Copy the committed example file and replace the placeholder with a real key.

```bash
cp Config.example.xcconfig Config.xcconfig
```

Edit `Config.xcconfig` so it contains the key.

```text
API_KEY=your_newsapi_key_here
```

`Config.xcconfig` is listed in `.gitignore`. The key is read from the built `Info.plist` key `APIKey`, which maps to `$(API_KEY)`. `Config.apiKey` rejects empty values, the unresolved `$(API_KEY)` literal, and the example placeholder. `APIClient` sends the key in the `X-Api-Key` request header.

If the key is missing, the app shows this message in the normal error state: `NewsAPI key is missing. Add API_KEY to Config.xcconfig and rebuild.`

### Generate the project

The `ARNews.xcodeproj` is generated from `project.yml`. Regenerate it after adding files or changing target settings.

```bash
xcodegen generate
```

XcodeGen also rewrites shared `.xcscheme` files. If you changed scheme Run settings locally, such as setting Build Configuration to Release or unchecking Debug executable, save the scheme before generation and restore it afterward.

### Run the app

Open the project and run the `ARNews` scheme on an iPhone simulator.

```bash
open ARNews.xcodeproj
```

Command line build example.

```bash
xcodebuild \
  -project ARNews.xcodeproj \
  -scheme ARNews \
  -configuration Debug \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  build
```

Replace `iPhone 17` with a destination from `xcrun simctl list devices available`. To build into a separate directory without touching Xcode state, add `-derivedDataPath <path>`.

Debug simulator builds add launch and first-open overhead. For realistic timing, set `Edit Scheme > Run > Info > Build Configuration` to `Release` and uncheck `Debug executable`. Keep `Debug executable` enabled when you need breakpoints.

### Build the test bundle

```bash
xcodebuild \
  -project ARNews.xcodeproj \
  -scheme ARNews \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  build-for-testing
```

The `NewsAppTests` target is already wired in `project.yml` and currently contains only `.gitkeep`. There are no committed automated test cases yet. See [Testing and quality](#testing-and-quality) for current status and planned coverage.

## Screens and flow

| Screen | Opened from | Main content |
| --- | --- | --- |
| Categories | App launch | Fixed list of 7 news categories with SF Symbol icon tile, title, and chevron |
| Sources | Tap a category | Breadcrumb `< Category`, stacked search field, plain white source list with 20-per-page client pagination |
| Articles | Tap a source | Breadcrumb `< Category / Source`, stacked search field, article cards with server pagination, pull to refresh, and API search on keyboard submission |
| ArticleDetail | Tap an article | Custom top bar with circular back button, centered URL pill, circular share button, and full WKWebView |

Navigation flow:

1. Launch opens Categories as the root screen. The native navigation bar is hidden there and a 34 pt title plus subtitle sit directly below the status area.
2. Tapping a category pushes Sources. The navigation bar returns with a plain chevron plus category label group and a stacked `UISearchController` search field below it.
3. Tapping a source pushes Articles. The breadcrumb becomes `< Category / Source`, with the parent category in gray regular type, a light slash, and the current source in semibold label color.
4. Tapping an article pushes ArticleDetail. The native navigation bar hides again, replaced by the design's browser-like top bar and a full-width WKWebView.
5. Back navigation pops the stack and preserves the previous screen's controller, search text, and scroll state. ArticleDetail restores the native navigation bar before Articles becomes visible again.

## Features

- **Categories root** with the fixed NewsAPI category list, local entity mapping, rounded-square SF Symbol tiles, 34 pt bold title, subtitle `Choose a topic to explore`, 16 pt screen insets, card rows, and no network request. The root screen hides the navigation bar so the title sits at the top safe area without a reserved empty large-title row.
- **Sources list** fetched by category from NewsAPI. Includes local case-insensitive filtering on source name and description, client-side endless scroll revealing 20 items at a time, stacked search field, plain white rows without separators, 44 pt letter avatars with deterministic system colors, two-line descriptions, right chevrons, and skeleton loading.
- **Articles list** fetched from `/v2/everything` by source. Includes server-backed search submitted from the keyboard, 20 item server pagination with `page` and `pageSize`, URL deduplication, removal of `[Removed]` and empty-URL items, pull to refresh, rounded article cards with subtle shadow, 96 pt rounded thumbnails, three-line titles, calendar date footer, and Kingfisher image loading.
- **ArticleDetail screen** with a custom top bar, circular back and share buttons, centered URL pill with lock icon, full WKWebView body, loading indicator, error state with Retry, and share sheet using the article URL. No bookmark icon.
- **Empty, loading, and error states** on every list screen. Lists use layout-matched skeletons instead of centered activity indicators. ArticleDetail uses the existing loading indicator and shares `ErrorStateView` with Retry.
- **Dark Mode and Dynamic Type** using system colors and `UIFontMetrics` scaled fonts. Breadcrumb and URL labels truncate at the tail instead of clipping.
- **Only SnapKit and Kingfisher** as SPM dependencies. No Storyboard, no SwiftUI, no Alamofire, no extra UI libraries.
- **No code comments** in application source. The project convention is self-describing types and methods instead of explanatory comments.

## Flow recording

The recording covers the complete Categories to ArticleDetail flow with both negative and positive search cases.

![ARNews full flow recording showing Categories, Sources search negative and positive cases, Articles search negative and positive cases, ArticleDetail scrolling, and the iOS share sheet](docs/assets/arnews-flow-tour.gif)

1. Pick the Technology category from Categories.
2. In Sources, search `zzzz` to show the No Sources state, clear the query, then search `Crunch` to filter TechCrunch and TechCrunch (CN).
3. Pick TechCrunch and wait for Articles to load from skeleton rows to article cards.
4. In Articles, enter `fitnes` and tap keyboard Search to show the No Articles state, clear the query, then enter `fitness` and tap Search to show the matching article cards.
5. Pick the Whoop fitness bands article and wait for the ArticleDetail WebView to load.
6. Scroll the article and tap Share to open the iOS share sheet with the article URL.

Recording note. The tour GIF drives the production Categories, Sources, Articles, and ArticleDetail screens with temporary local fixture responses for source and article list data so the capture stays deterministic and does not consume the NewsAPI developer quota. The fixtures were removed before the final build. Search behavior, empty states, card rendering, article detail loading, scrolling, and the share sheet all use the production UI and Presenter flow. The ArticleDetail page is the live TechCrunch article URL.

## Architecture

ARNews is a classic four-module UIKit VIPER application. Each module owns its own View, Presenter, Interactor, Entity, and Router surface. Module state is local to the Presenter. There is no global store.

### Stack

| Concern | Choice |
| --- | --- |
| Language | Swift 6 with complete strict concurrency |
| Minimum OS | iOS 17 |
| UI | UIKit, programmatic only |
| Architecture | VIPER classic, four feature modules |
| Navigation | `UINavigationController` stack, Router owns push and pop |
| Layout | SnapKit |
| Lists | `UITableView` with `UITableViewDiffableDataSource` |
| Search | `UISearchController` in the navigation bar with stacked placement |
| Networking | `URLSession` with async/await, no Alamofire |
| Decoding | `Codable` structs |
| Images | Kingfisher with placeholder and cache, cancel on cell reuse |
| WebView | `WKWebView` with `WKNavigationDelegate` |
| Project generation | XcodeGen via `project.yml` |
| Config | `Config.xcconfig` mapped to `Info.plist` key `APIKey` |
| Tests | XCTest target scaffolded, permanent test files still planned |
| Dependencies | Swift Package Manager only, SnapKit 5.7.1+ and Kingfisher 8.0.0+ |

### Project structure

```text
NewsApp/
  App/
    AppDelegate.swift
    SceneDelegate.swift
    Info.plist
  Core/
    Components/
      EmptyStateView.swift
      ErrorStateView.swift
      LoadingView.swift
    Config/
      Config.swift
    Extensions/
      Date+Format.swift
    Network/
      APIClient.swift
      APIEndpoint.swift
      APIError.swift
  Modules/
    Categories/
      CategoriesEntity.swift
      CategoriesInteractor.swift
      CategoriesPresenter.swift
      CategoriesRouter.swift
      CategoriesViewController.swift
      Views/
        CategoryCell.swift
    Sources/
      SourcesEntity.swift
      SourcesInteractor.swift
      SourcesPresenter.swift
      SourcesRouter.swift
      SourcesViewController.swift
      Views/
        SourceCell.swift
        SourceSkeletonCell.swift
    Articles/
      ArticlesEntity.swift
      ArticlesInteractor.swift
      ArticlesPresenter.swift
      ArticlesRouter.swift
      ArticlesViewController.swift
      Views/
        ArticleCell.swift
        ArticleSkeletonCell.swift
    ArticleDetail/
      ArticleDetailEntity.swift
      ArticleDetailInteractor.swift
      ArticleDetailPresenter.swift
      ArticleDetailRouter.swift
      ArticleDetailViewController.swift
  Resources/
    Assets.xcassets/
      AppIcon.appiconset/
      Contents.json
NewsAppTests/
  .gitkeep
ARNews.xcodeproj/
Config.example.xcconfig
Config.xcconfig (local only, gitignored)
project.yml
README.md
```

### VIPER responsibilities

| Layer | Current types | Responsibility |
| --- | --- | --- |
| View | `CategoriesViewController`, `SourcesViewController`, `ArticlesViewController`, `ArticleDetailViewController` | Owns UIKit views, SnapKit constraints, table views, diffable data sources, search controllers, refresh controls, WebView, and the system share sheet. Renders Presenter state and forwards user events. Makes no API calls and holds no business rules. |
| Presenter | `CategoriesPresenter`, `SourcesPresenter`, `ArticlesPresenter`, `ArticleDetailPresenter` | `@MainActor`. Owns nested `ViewState`, module data, pagination guards, search query handling, request cancellation, error copy, and share/back decisions. Holds a weak View and never imports SnapKit or URLSession. |
| Interactor | `CategoriesInteractor`, `SourcesInteractor`, `ArticlesInteractor`, `ArticleDetailInteractor` | Calls `APIClientProtocol` for NewsAPI modules, performs local filtering and cleanup, and holds the `ArticleDetailItem` request source. Imports Foundation only, never UIKit. |
| Entity | `NewsCategory`, `NewsSource`, `Article`, `ArticlesResponse`, `ArticleDetailItem`, `APIErrorResponse` | Decodable and Hashable value types plus enums. No behavior beyond small formatting helpers such as `NewsCategory.title`, `iconName`, and `NewsSource.initial`. |
| Router | `CategoriesRouter`, `SourcesRouter`, `ArticlesRouter`, `ArticleDetailRouter` | Owns `static createModule` wiring and stack navigation. Categories pushes Sources, Sources pushes Articles, Articles pushes ArticleDetail, and ArticleDetail pops back. Routers hold a weak ViewController reference to avoid retain cycles. |

Module wiring follows one direction.

1. Router creates Interactor, Router, and Presenter.
2. Router creates ViewController with the Presenter injected through its initializer.
3. Router sets `presenter.view` and `router.viewController` weakly.
4. View events call Presenter methods. Presenter decides state and either asks View to render or asks Router to navigate.
5. Presenter calls Interactor for data or local cleanup. Interactor talks to `APIClientProtocol` and returns typed models.

Protocols stay beside their owning types inside each module folder. Presenter `ViewState` enums are nested per module and conform to `Equatable`, so identical state names cannot collide in one app target.

### Navigation and module wiring

| Route | Owner | Parameter | Result |
| --- | --- | --- | --- |
| Categories to Sources | `CategoriesRouter` | `NewsCategory` | Pushes `SourcesRouter.createModule(category:)` |
| Sources to Articles | `SourcesRouter` | Stored category plus selected `NewsSource` | Pushes `ArticlesRouter.createModule(category:source:)` |
| Articles to ArticleDetail | `ArticlesRouter` | Trimmed valid article URL plus title | Builds `ArticleDetailItem` and pushes `ArticleDetailRouter.createModule(item:)` |
| ArticleDetail to Articles | `ArticleDetailRouter` | None | Pops one level after Presenter back event |

`SourcesRouter` stores the selected category so the Articles breadcrumb can show both parent category and current source without adding global state. `ArticlesRouter` validates `article.url` before creating an `ArticleDetailItem`. A malformed URL is ignored instead of pushing a broken screen or crashing.

ArticleDetail hides the native navigation bar in `viewWillAppear` and restores it in `viewWillDisappear`. Categories uses the same pattern because it is the root page with a custom header. Sources and Articles keep the native navigation bar because their breadcrumbs live in bar button items.

### Search behavior

The two list screens intentionally behave differently because their data sets and API semantics differ.

**Sources search is local and immediate.** `SourcesInteractor` receives the full source list once per category. `SourcesViewController` uses a stacked `UISearchController`. Every text change calls `SourcesPresenter.searchQueryChanged`, which stores the query, asks the Interactor to filter `name` and `description` with localized case-insensitive contains, resets pagination to page 1, and renders the visible slice. No network request runs while typing. Clearing the text restores the full source list.

**Articles search submits from the keyboard.** `ArticlesViewController` uses a stacked `UISearchController` but does not set `searchResultsUpdater` and does not fetch on every keystroke. It becomes the search bar delegate and calls `ArticlesPresenter.searchQuerySubmitted` from `searchBarSearchButtonClicked`. Typing alone changes nothing. Clearing with the `x` alone does nothing. Submitting empty or whitespace text, tapping Cancel, or dismissing the search controller restores the default article list. Submitting the exact normalized query again is ignored.

The original task described a 500ms debounced Articles search while typing. Product review changed that interaction to explicit keyboard submission so NewsAPI receives only intentional queries. The current implementation has no debounce timer because requests cannot start from typing.

The reason for the split is cost and API fit. Sources are small, already fetched, and naturally filtered in memory. Articles are server-paginated and expensive to query per keystroke, and NewsAPI keyword search is full-word matching rather than fuzzy search. Explicit submission also removes the common spelling-in-progress failure where every partial word briefly becomes a search request.

### Pagination and race handling

**Sources pagination is client side.** `SourcesPresenter` keeps `allSources` and `filteredSources`, stores `currentPage`, and exposes `sources = filteredSources.prefix(currentPage * 20)`. `hasMore` compares the visible count with the filtered count. `loadNextPage` guards `state == .loaded`, `hasMore`, and `!isLoadingMore`. It sets `isLoadingMore`, appends two skeleton placeholder rows to the live table, yields to the next main actor turn so the footer renders, increments the page, reveals the next 20 sources, removes the skeleton rows, and renders loaded state again. Search and filter changes cancel pagination, reset page 1, clear `isLoadingMore`, and remove any footer skeleton.

**Articles pagination is server side.** `ArticlesPresenter` starts at page 1 with `pageSize = 20`. `loadNextPage` guards loaded state, `hasMore`, `!isLoadingMore`, and `!isLoadingFirstPage`. It shows two footer skeleton rows, requests `page + 1` with the current submitted query, appends only URLs not already present, updates `currentPage`, `totalResults`, and `hasMore`, then removes skeleton rows and renders.

`hasMore` is `articles.count < totalResults && !pageArticles.isEmpty`. The empty-page guard prevents an infinite request loop when the API returns an empty page early or when a page contains only duplicate URLs. Deduplication preserves the first occurrence and keeps order stable. The same URL helper also deduplicates the initial page.

Article search and refresh use explicit request identity and cancellation to prevent stale data.

- `searchQuerySubmitted` normalizes once, ignores unchanged queries, stores `currentQuery`, and calls the first-page loader with loading state.
- `loadFirstPage` cancels the active page load and pagination task, clears footer skeletons, increments `requestID`, captures that id, sets `isLoadingFirstPage = true`, and starts a new task.
- After every await the task checks `!Task.isCancelled` and `requestID == currentRequestID`. A stale response can therefore never render, even if the underlying mock or network closure ignores cancellation.
- `CancellationError` is caught silently so user actions do not become error banners.
- `refresh` keeps the current list visible, cancels pagination, resets page 1 with the last submitted query, and sets `isLoadingFirstPage`. Scrolling during refresh cannot start a concurrent page 2 request because `loadNextPage` checks that flag.
- View calls `refreshControl.endRefreshing()` at the top of every `render(state:)`, covering loaded, empty, error, and interrupted refresh paths.
- Pagination failure removes the footer skeleton once and moves to the standard error state. Retry reloads page 1 with the current submitted query. Pagination errors replace the list deliberately instead of leaving a stale list with no recovery affordance.

Diffable identifiers use `Article` equality and hash by URL. Because pull to refresh returns the same identifiers for the same URLs, the loaded snapshot calls `snapshot.reconfigureItems(items)` before `apply` with `animatingDifferences: false`. Without that call, diffable data source would treat rows as unchanged and skip the cell provider, leaving old titles or thumbnails visible.

**Date and URL state are local.** `currentQuery` is the last submitted query, not unsubmitted text in the search bar. Pull to refresh and pagination both read `currentQuery`, so they stay aligned with the visible result set. Sources state is local to its Presenter in the navigation stack, so popping back from Articles restores the source query and pagination slice.

### Skeleton loading

List loading is designed to match real content rather than replace it with a spinner.

- **Sources** uses `SourceSkeletonCell`, copied from `SourceCell` with the same avatar diameter, label fonts, image constraints, chevron, and text insets. Dummy labels and a dummy initial use `textColor = .clear` so they remain invisible while still driving intrinsic height. Gray overlay shapes are constrained to the label frames. The initial skeleton snapshot applies 10 rows. Pagination appends two footer skeleton rows.
- **Articles** uses `ArticleSkeletonCell`, copied from `ArticleCell` with the same card inset, 16 pt corner radius, 96 pt thumbnail container, title font, date row, and vertical centering. It keeps a transparent dummy title and date text so self-sizing height matches the real card, while gray bars and a calendar icon form the visible skeleton. The initial skeleton snapshot applies 6 cards. Pagination appends two footer cards.
- Both skeleton cells live in the same table and diffable data source as real rows. The cell provider branches on `.initialSkeleton`, `.pageSkeleton`, or real items. Skeleton cells set `selectionStyle = .none` and an accessibility label such as `Loading source` or `Loading article`.
- Date labels in both real and skeleton article cells use `setContentHuggingPriority(.required, for: .horizontal)`. Without it, a horizontal stack stretches the date frame across the column and the skeleton date bar looks like a full-width third title line.
- Skeleton loading is verified in simulator screenshots in light and dark mode. There is no activity indicator in list views. ArticleDetail uses the existing centered activity indicator because WebView content has no cell shape to mirror.

### Breadcrumb and top bars

Native navigation bar titles are not used for the Sources or Articles breadcrumbs. Both screens place bar content in custom-view bar items.

**Sources** places a 24 pt chevron button and semibold 17 pt category label inside one horizontal `UIStackView` with 4 pt spacing and center alignment. The stack is a single custom-view `UIBarButtonItem`. On iOS 26 and later the item sets `hidesSharedBackground = true` and `sharesBackground = false`, so the chevron and label render as plain chrome instead of a shared glass capsule. The label truncates at the tail with a 240 pt width cap.

**Articles** uses the same single custom-view stack and 4 pt spacing for consistency. It contains a 24 pt chevron button, a gray regular 17 pt parent category button, a light 17 pt slash label, and a semibold 17 pt current source label. The back chevron and parent category button both pop one level. Parent width is capped at 140 pt and current source width at 150 pt, both with low horizontal compression resistance so long names truncate at the tail. The chevron and parent label are grouped tightly, while the parent button remains separately tappable.

**ArticleDetail** hides the native navigation bar and renders a browser-like bar directly below the safe area with a 16 pt top inset and 16 pt side insets. The back and share buttons are 44 pt circles with `secondarySystemGroupedBackground` fill, a separator border, a subtle shadow, `arrow.left` and `square.and.arrow.up` icons, and label tint. The URL pill is 44 pt tall, centered between the buttons, capped by leading and trailing inequalities, and filled with `secondarySystemFill`. It contains a lock icon plus a footnote URL label in `secondaryLabel`, truncating at the tail.

**URL display formatting** removes the scheme and leading `www.`, keeps host and path, and drops query and fragment. For example, `https://www.bbc.com/news/world?x=1#top` displays as `bbc.com/news/world`. A root path displays as just the host. The full URL is still what WKWebView loads and what Share sends.

**Categories** hides the native navigation bar and renders a 34 pt bold title using `.largeTitle` metrics plus subtitle using `.subheadline` metrics in a direct subview stack pinned 16 pt below the safe area. The table starts 16 pt below that header stack. This avoids both the reserved inline-bar row of a native large title and Auto Layout conflicts from an Auto Layout `tableHeaderView`.

### WebView loading lifecycle

`ArticleDetailPresenter` owns `ViewState` with `.loading`, `.loaded`, and `.error(String)`. `ArticleDetailViewController` owns the `WKWebView`, `LoadingView`, and `ErrorStateView`. The Presenter is the only layer that decides state and messages.

1. View `viewDidLoad` builds the top bar, WebView, loading overlay, and error overlay, then calls `presenter.viewDidLoad`.
2. Presenter sets `.loading`, tells View to start the loading indicator, asks `ArticleDetailInteractor` for a `URLRequest`, and calls View `load(request:)`.
3. View stops any previous WebView load and loads the new request. This makes Retry deterministic and avoids overlapping navigations.
4. `webView(_:didCommit:)` calls `presenter.webViewDidCommitNavigation()`, which moves loading to loaded and stops the spinner. `didFinish` calls `webViewDidFinishLoading`, which marks loaded idempotently if the state is still loading.
5. `didFail` and `didFailProvisionalNavigation` route to error with the localized error message. `NSURLErrorCancelled` is ignored so Stop/Retry does not flash an error screen. `webViewWebContentProcessDidTerminate` routes to the same error state with a fallback message. Empty or whitespace error messages use `Unable to load this article.`
6. Error state stops the spinner, hides the WebView, and shows `ErrorStateView` with Retry. Retry reruns the same load flow.
7. Back calls Presenter, then Router pops. Share calls Presenter, which passes the article URL to View. View presents `UIActivityViewController` with only the URL and anchors the popover to the share button. `presentedViewController` is checked to prevent double presentation.

Loading hides on content commit because real publisher pages can keep third-party ad and tracking resources loading long after the article is readable. During verification, a TechCrunch article committed content quickly while `didFinish` did not fire within 19 seconds, leaving a spinner over already visible content. Hiding on commit avoids that stuck state while `didFinish` and failure callbacks still finalize or convert state later.

Known limitation. HTTP error pages returned by the website itself, such as a site 404 or 500 HTML page, are treated as loaded web content. Only WKWebView navigation failures and process termination show the error state.

### Error handling

`APIClient` is the single network boundary used by the app modules.

- It reads `Config.apiKey` and throws `APIError.missingAPIKey` when the key is empty.
- It builds the URL from `APIEndpoint.makeURL()` using `URLComponents` query items and sets `X-Api-Key` plus `Accept: application/json`.
- It uses `URLSession.data(for:)` with async/await.
- `URLError.cancelled` maps to `CancellationError`, which Presenter catches silently.
- `notConnectedToInternet`, `networkConnectionLost`, `dataNotAllowed`, and `internationalRoamingOff` map to `.offline`.
- `timedOut` maps to `.timedOut`, other URL errors map to `.network`.
- Non-2xx responses attempt to decode `APIErrorResponse` before throwing. HTTP 429 or API code `rateLimited` maps to `.rateLimited`, which shows `Too many requests. Please wait a moment and try again.` API key codes map to `.invalidAPIKey`, other API codes map to `.api(code:message:)`, and unparseable responses fall back to `.http(statusCode:message:)`.
- Empty, unresolved, or placeholder keys never reach the network.

All list screens and ArticleDetail wire `ErrorStateView.onRetry` to a Presenter retry method. Empty states use `EmptyStateView` with optional SF Symbol icon and never leave a blank table. API errors surface `LocalizedError.errorDescription`, so offline, timeout, key rejection, and rate limiting receive specific copy.

### Why these choices

- **VIPER over heavier patterns.** Four small screens with clear data and navigation boundaries do not need a global store. Local Presenter state keeps each module testable and prevents cross-screen coupling. Router only owns navigation, Interactor only owns data access and cleanup.
- **Programmatic UIKit.** The project scope locks UIKit without Storyboards or SwiftUI. SnapKit keeps layout readable in one `setupConstraints` per view or cell.
- **UITableView with diffable data source.** Lists have heterogeneous items, skeleton placeholders, reloads, and deduplication. Diffable snapshots avoid index math bugs and make skeleton to real data transitions explicit.
- **No third dependency.** SnapKit covers layout and Kingfisher covers image loading with cancellation and caching. Everything else uses system frameworks such as WebKit, UIKit, and Foundation.
- **Config through xcconfig and Info.plist.** The key never appears in Swift source. `Config.example.xcconfig` is safe to commit and tells a new contributor exactly which setting is required.
- **No comments in source.** Code reads through type and method names, small private helpers, and clear protocol boundaries. The project intentionally omits explanatory comments.

## Data and API

Base URL is `https://newsapi.org`. Every request uses `GET` and the `X-Api-Key` header.

### Endpoints

| Feature | Endpoint | Query parameters | Notes |
| --- | --- | --- | --- |
| Categories | None | None | Hardcoded `NewsCategory` enum with 7 values. NewsAPI exposes no categories endpoint used by the app. |
| Sources | `GET /v2/top-headlines/sources` | `category` | One request per category. No page or pageSize. Response `sources` mapped to `NewsSource`. |
| Articles | `GET /v2/everything` | `sources`, `page`, `pageSize`, optional `q` | Source id comes from `NewsSource.id`. `pageSize` is always 20. `q` is omitted when the normalized query is nil. |

`APIEndpoint` owns URL construction. `sources` returns `/v2/top-headlines/sources?category=...`. `articles` returns `/v2/everything?sources=...&page=...&pageSize=20`, with `q=...` appended only for a non-empty query. Query values are passed through `URLQueryItem`, never string interpolation, so spaces and search text are encoded safely.

### Category mapping

| Category | Title shown | SF Symbol |
| --- | --- | --- |
| `business` | Business | `briefcase.fill` |
| `entertainment` | Entertainment | `film.fill` |
| `general` | General | `newspaper.fill` |
| `health` | Health | `heart.fill` |
| `science` | Science | `flask.fill` |
| `sports` | Sports | `sportscourt.fill` |
| `technology` | Technology | `cpu.fill` |

Categories are fixed locally. Tapping a category pushes Sources with that enum case, which becomes the API path `category=technology` or equivalent raw value.

### Article cleanup and pagination

`ArticlesResponse` contains `status`, `totalResults`, and `articles`. Each `Article` has `source` (`ArticleSource` with optional `id` and required `name`), optional `author`, required `title`, optional `description`, required `url`, optional `urlToImage`, required `publishedAt`, and optional `content`.

`ArticlesInteractor` filters response articles in this order.

- Drop items whose title is exactly `[Removed]`.
- Drop items whose `url` is empty after trimming whitespace.
- Return a cleaned `ArticlesResponse` with the same status and total count.

`ArticlesPresenter` then deduplicates by `url` before applying a snapshot or appending a page. Equality and hashing for `Article` use `url`, so duplicate rows cannot produce duplicate diffable identifiers. `NewsSource` identifies by `id`, and category identifies by enum raw value.

Pagination details:

- First page uses `page=1`, `pageSize=20`, and the current normalized query. Initial loading shows 6 skeleton cards.
- Appending uses `page = currentPage + 1` with the same query and shows 2 footer skeleton cards while fetching.
- `hasMore` stops when the unique article count reaches `totalResults` or when the returned page has no articles.
- Refresh resets page 1, replaces the list, and uses the last submitted query. It keeps the list visible while refreshing and never shows a full-screen loading snapshot for refresh.
- A failed page load transitions to error state. Retry reloads page 1 with the current query.
- Missing `urlToImage` or an invalid image URL leaves the gray rounded placeholder with a photo icon visible. Missing or unparseable `publishedAt` hides the date row. `formattedArticleDate` formats valid ISO8601 dates as `d MMM, yyyy` with `en_US_POSIX`.

`ArticleDetailItem` holds the article title and URL. The detail screen does not call NewsAPI for article bodies because ArticleDetail is scoped to load the article website in WKWebView.

### NewsAPI search behavior

NewsAPI `/v2/everything` keyword search uses complete words with normal matching, not partial-word prefix completion or typo correction. This was verified against the live API for source `australian-financial-review`.

- `q=Fitness` returned `totalResults: 1` with `Fitness First trails weight-loss jabs with workouts`.
- `q=fitness` returned the same single result.
- `q=fitnes` returned `totalResults: 0`.

Because ARNews sends the submitted query unchanged as `q`, a partial or misspelled word such as `fitnes` correctly produces the empty state. There is no client-side fuzzy fallback or spell correction. Users must submit the full intended word. This is expected NewsAPI behavior, not an app error.

Keyword search applies only to Articles. Sources filter locally against the already fetched list, so `Sources` search does match partial strings in source name and description.

### Error responses

NewsAPI error responses follow this shape.

```json
{
  "status": "error",
  "code": "apiKeyInvalid",
  "message": "Your API key is invalid or incorrect."
}
```

Codes seen in the specification include `apiKeyDisabled`, `apiKeyExhausted`, `apiKeyInvalid`, `apiKeyMissing`, `parameterInvalid`, `parametersMissing`, `rateLimited`, `sourcesTooMany`, `sourceDoesNotExist`, and `unexpectedError`. HTTP status handling covers 400, 401, 429, and 500. `APIClient` treats HTTP 429 or code `rateLimited` as rate limiting and shows a dedicated retry message. Key codes show the API message when present and otherwise show a key configuration message.

## Testing and quality

### Current status

- `NewsAppTests` is a real unit test target defined in `project.yml` and referenced by the `ARNews` scheme test action.
- `NewsAppTests` currently contains only `.gitkeep`. There are no committed test files yet, so there is no coverage report or automated test count to claim.
- `xcodebuild build` succeeds for the app target.
- `xcodebuild build-for-testing` succeeds for the app and test target.
- The only build warning observed is the benign AppIntents processor message `Metadata extraction skipped, no AppIntents.framework dependency found`.
- During feature implementation, temporary XCTest presenter harnesses were used for Presenter state, pagination, search submission and cancellation, refresh, error and retry, share, back routing, and URL display formatting, then removed before commits.
- Simulator verification covered light mode, dark mode, skeleton loading, loaded lists, source and article breadcrumb spacing, article cards and thumbnails, ArticleDetail top bar and WebView, and ArticleDetail error state with Retry.
- Live API smoke checks verified category source counts, pages, and search responses against NewsAPI. No API key or real key value is recorded in the repository.

### Manual verification checklist

1. Run the app on a simulator with a valid key and confirm Categories shows 7 cards with icons and no empty top navigation row.
2. Tap Technology and confirm Sources loads with `< Technology` breadcrumb, stacked search field, source rows, and skeleton loading.
3. Search `Tech` in Sources and confirm local filtering updates immediately without a network request. Clear search and confirm all sources return.
4. Scroll Sources to the bottom and confirm the next 20 sources appear with footer skeleton rows.
5. Tap a source and confirm Articles shows `< Technology / SourceName`, loads cards with thumbnails and dates, and paginates when scrolling.
6. Type `fitnes` in Articles and confirm nothing is sent. Tap keyboard Search and confirm empty state. Type `fitness`, tap Search, and confirm results appear.
7. Tap Cancel in Articles and confirm the default article list returns. Tap clear `x` alone and confirm no request occurs until Search is submitted.
8. Pull to refresh Articles and confirm the list resets to page 1 with the last submitted query.
9. Tap an article and confirm ArticleDetail opens with the custom top bar, URL pill, no bookmark, loading indicator, and loaded WKWebView.
10. Tap Share, confirm the share sheet uses the article URL. Tap Back and confirm the native Articles navigation bar and breadcrumb are restored.
11. Repeat key screens in dark mode and check that system colors and Dynamic Type remain readable.
12. Disable network in Sources, Articles, and ArticleDetail, confirm error state and Retry, restore network, and retry.
13. Search gibberish in Articles and confirm Empty state, not a blank table.
14. Rotate or tap around a long category or source name and confirm breadcrumb labels truncate at the tail without clipping.

### Planned automated tests

Planned unit tests cover Presenter logic with an injected `MockAPIClient` and no real network. Planned files are:

- `NewsAppTests/MockAPIClient.swift`
- `NewsAppTests/SourcesPresenterTests.swift`
- `NewsAppTests/ArticlesPresenterTests.swift`
- Optional future `ArticleDetailPresenterTests.swift` and a `CategoriesPresenter` test once tests become a committed deliverable

The intended coverage is Presenter state machines, page reset on search, pagination guard behavior, `hasMore` stop, empty state, error and retry, article deduplication, request arguments, and ArticleDetail loading, error, retry, share, and back routing. Test naming follows `test_<method>_<condition>_<expectedResult>` when permanent tests are added. The current code already keeps Interactor and APIClient behind protocols so those tests can run without network access.

## Commands

| Command | Purpose |
| --- | --- |
| `cp Config.example.xcconfig Config.xcconfig` | Create local secret config file |
| `xcodegen generate` | Regenerate `ARNews.xcodeproj` from `project.yml` |
| `open ARNews.xcodeproj` | Open in Xcode |
| `xcodebuild -project ARNews.xcodeproj -scheme ARNews -destination 'platform=iOS Simulator,name=iPhone 17' build` | Build the app target |
| `xcodebuild -project ARNews.xcodeproj -scheme ARNews -destination 'platform=iOS Simulator,name=iPhone 17' build-for-testing` | Build app and test bundle |
| `xcodebuild -project ARNews.xcodeproj -scheme ARNews -destination 'platform=iOS Simulator,name=iPhone 17' test` | Run XCTest tests once permanent test files exist |

No npm, Ruby, Fastlane, or custom build script exists. XcodeGen is development tooling, not an app dependency.

## Security

- `Config.xcconfig` contains `API_KEY` and is gitignored. Only `Config.example.xcconfig` with `REPLACE_WITH_YOUR_NEWSAPI_KEY` is tracked.
- `Config.apiKey` reads `Info.plist` key `APIKey` and rejects empty, unresolved, and placeholder values.
- `APIClient` sends the key only through `X-Api-Key` under HTTPS base URL `https://newsapi.org` and never logs or interpolates the key in URLs.
- URLs and query items are built with `URLComponents` and `URLQueryItem`, so user search text is encoded safely.
- No local database stores article content or user data. Kingfisher keeps its own image memory and disk cache for loaded thumbnails.
- WKWebView uses a default configuration with no custom URL scheme handlers, no injected scripts, and no JavaScript bridges.
- Article URLs from NewsAPI are trimmed and validated with `URL(string:)` before navigation. Malformed strings are ignored.
- The API key is still a client-held secret at runtime because NewsAPI authenticates the device directly. Treat the key as rotatable and never reuse it as a private server secret.
- No analytics SDK, crash reporter, or ad framework is included.

## Contributing

Contributors should preserve these constraints.

- Use Swift 6 strict concurrency, iOS 17 minimum, programmatic UIKit only, and VIPER module boundaries.
- Keep Router as the only layer that pushes or pops screens.
- Keep Presenter free of UIKit and URLSession. Keep View free of API calls and business rules.
- Use SnapKit for layout, Kingfisher for images, and no additional dependencies unless the project scope changes.
- Use system colors and Dynamic Type fonts so Dark Mode stays intact.
- Do not add code comments or explanatory comments to application source.
- Do not add Saved, tab bar, read time, SwiftUI, Storyboard, local database, or global state.
- Never commit `Config.xcconfig`.
- Use imperative scoped commit messages such as `feat(sources): add local search filter` and `fix(articles): ignore stale search response`.
- Before requesting review, run `xcodebuild build` and `xcodebuild build-for-testing`, check light and dark mode screenshots, and report positive and negative cases honestly.

If implementation behavior intentionally differs from the original scope, update this README and call out the difference explicitly.
