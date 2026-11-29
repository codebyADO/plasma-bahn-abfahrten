# Changelog

All notable changes to Bahn Abfahrten are listed here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), the versions follow the `Version` in `metadata.json`.

## [5.1.0] - 2026-11-29

### Added
- If the list is shorter than the configured number of departures (typically because of a filter, e.g. a line
  that only runs once an hour), the widget now loads further time windows automatically, up to 12 hours ahead.
  The first two hours are still loaded on every refresh. The later windows are fetched in batches of five with a
  one-second pause (DB limit: 10 requests per second) and reused for 20 minutes.
- Departures for which the API delivers no real-time data now say "scheduled" instead of "on time",
  in a slightly dimmed text colour. "On time" in green is only shown when the DB has a real-time forecast.
- Changing the filter or the number of departures in the settings reloads the list if it became too short.

### Changed
- The refresh hint in the settings now says that a refresh sends at least 4 requests (more if a filter leaves
  too few departures).
- README (English and German): new sections and wording for the extended preview, "scheduled", the number of
  requests and the real-time data limit.

## [5.0.9] - 2026-11

First public release (GitHub and KDE Store). Versions 5.0.1 to 5.0.8 were builds for testing.

### Features at this point
- Departure board for one stop: planned time, actual time with delay in minutes, line, destination, platform.
  Changed destinations and platforms are highlighted; notes (delay reason, replaced stops, replacement service)
  can be expanded per row. Delay reasons are only shown for trains that are late or cancelled.
- Coupled trains (same time and platform, different destinations) are shown in one row.
- Station search (DB StaDa) in the settings; filters by line and by stops on the route; number of departures and
  refresh interval configurable.
- API key stored in the system keyring (e.g. KDE Wallet) via `secret-tool`, with a plain-text fallback.
- "Keep open" pin button; buttons in the order refresh, settings, keep open.
- Monochrome panel symbol that follows the light/dark theme; colour icon for the widget list.
- Keyboard and screen reader (Orca) support: all rows, the status line and the footer can be reached with Tab.
- English and German interface; the name "Bahn Abfahrten" in all languages.
- Column widths adapt to the content (line names such as "RE 9/RB 59" are no longer cut off).
- License GPL-3.0-or-later; data: Deutsche Bahn.

### Changed in the 5.0 line
- The widget was renamed to "Bahn Abfahrten"; the ID is now `io.github.codebyado.bahnabfahrten` and the keyring entry
  uses the same name. After the change from older versions the widget has to be added again and the client ID,
  API key and stop entered once more.
- The translation files are no longer part of the installable `.plasmoid` file.
