# Bahn Abfahrten

*[Deutsche Version](README.de.md)*

A KDE Plasma 6 widget that shows the next departures and delays for a Deutsche Bahn stop. It uses the
official DB APIs (OpenBoards and StaDa).

> Unofficial project. It is not affiliated with or endorsed by Deutsche Bahn AG.

Source code and bug reports: [github.com/codebyADO/plasma-bahn-abfahrten](https://github.com/codebyADO/plasma-bahn-abfahrten)

## Screenshots

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/popup-en-dark.png">
  <img src="docs/screenshots/popup-en-light.png" alt="Bahn Abfahrten popup with departures, one row expanded to show the delay reason" width="677">
</picture>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/config-en-dark.png">
  <img src="docs/screenshots/config-en-light.png" alt="Settings page of Bahn Abfahrten" width="600">
</picture>

Screenshots follow your light or dark GitHub theme. The delay reason in the expanded row is shown in German
because the DB only provides it in German (see [Languages](#languages)).

## Features

- **Departure board** for any stop you choose: planned departure, actual time with the delay in
  minutes, line, destination and platform.
- **Colour and text:** on time is green, a small delay orange, 5 minutes or more and cancellations red.
  "scheduled" (plain text colour) means the API delivers no real-time data for that departure, so the
  widget does not claim it is on time.
  Cancellations also appear as text ("cancelled") and the planned time is struck through, so colour is
  never the only information. Changed destinations and platforms are highlighted.
- **Coupled trains** (split/join services) with the same departure time and platform but different
  destinations are shown in one row, e.g. "Freising / München Flughafen Terminal". Their notes and
  delay are combined, and the filter applies if any part matches.
- **Details for a trip:** rows with notes (delay reason, changed destination or platform, replacement
  service, possible further disruption) can be expanded and collapsed by click or keyboard.
  Delay reasons are only shown for trains that are at least one minute late or cancelled, because the
  DB often leaves a reason such as "delay from the previous trip" on a train that has already made up
  the time.
- **"Keep open":** the pin button at the top of the popup keeps the window open while you work in
  another application, as in the Plasma clock or the application launcher. The setting is remembered.
- **Stop search** in the settings, with a list of matches to choose from.
- **Filters:** only certain lines (e.g. `S1, RB 33`) and/or only trains going via or to certain stops
  (part of a name is enough).
- **Number of departures** (maximum) and **refresh interval** are configurable.
- **Preview of two hours, up to twelve if needed:** the widget always loads the next two hours. If the list
  is shorter than configured (typically because of a filter, e.g. a train that only runs every hour), it
  automatically loads further time windows, up to twelve hours ahead. The footer says how far the
  preview reaches. Trains that have left drop off the list every minute, without a new request.
- **Gentle on the API:** the widget only queries while the popup is open (see
  [Security and privacy](#security-and-privacy)).
- **Languages:** English and German interface, chosen by the system language.
- **Accessible** for screen readers and keyboard use (see [Accessibility](#accessibility)).

## Requirements

| What | Why |
|---|---|
| KDE Plasma **6.0 or newer** | The widget is a Plasma 6 plasmoid. It is not meant for Plasma 5. |
| Internet connection | To query the DB APIs |
| **Free access to the DB API** | Client ID and API key, see below |
| *Optional:* `secret-tool` and a password store | So the API key is not stored in plain text (recommended) |

### Getting access to the DB API

1. Create an account and sign in at [developers.deutschebahn.com](https://developers.deutschebahn.com).
2. Create an **application** there.
3. **Subscribe** the application to the two APIs **"OpenBoards"** and **"StaDa"** (station data).
4. Note the application's **client ID** and **API key**. You enter both in the widget settings.

According to the DB, access is free of charge. The portal's interface may change, so the labels can
differ slightly. The terms of use and the current limits are published there.

### Optional: password store for the API key

If possible, the API key is stored in the system's password store (e.g. KDE Wallet, GNOME Keyring or
KeePassXC). This needs the program `secret-tool`, which is part of `libsecret` or `libsecret-tools`:

| Distribution | Package (examples) |
|---|---|
| Debian, Ubuntu | `libsecret-tools` |
| Fedora | `libsecret` |
| Arch Linux | `libsecret` |
| openSUSE | `libsecret-tools` |

Many systems have it already. Check with `secret-tool --version`. Without it the widget still works, but
the key is stored in plain text in the Plasma configuration (see
[Security and privacy](#security-and-privacy)). The settings show below the "API key" field which case
applies.

## Installation

### From the KDE Store (easiest)

1. Right-click the desktop or a panel and choose **"Add or Manage Widgets…"**.
2. In the widget window click **"Get New…"** (Plasma before 6.2: **"Get New Widgets…"**), then
   **"Download New Plasma Widgets"**.
3. Search for **"Bahn Abfahrten"** and click **"Install"**.

The widget is also available on its store page: <https://store.kde.org/p/2382928/>

### From a file or folder

Either from the downloaded `.plasmoid` file (`kpackagetool6 --type Plasma/Applet --install <file>.plasmoid`,
replace `--install` by `--upgrade` for an update), or from the unpacked folder: in the folder that contains
`io.github.codebyado.bahnabfahrten`, run:

```sh
# First installation
kpackagetool6 --type Plasma/Applet --install io.github.codebyado.bahnabfahrten

# Update to a new version
kpackagetool6 --type Plasma/Applet --upgrade io.github.codebyado.bahnabfahrten
```

### Adding the widget

Right-click the desktop or a panel, choose **"Add or Manage Widgets…"** (older Plasma versions: "Add Widgets…"), search for
**"Bahn Abfahrten"** and drag it onto the desktop or into the panel.

After an update Plasma sometimes still shows the old version. Restarting the shell helps:

```sh
plasmashell --replace &
```

**Setting up:** on first start the widget tells you that the client ID and API key are missing.
Right-click the widget and choose **"Configure …"** (or use the "Settings" button in the popup), then

1. enter the client ID and API key,
2. search for your stop and choose it from the matches,
3. set filters, number of departures and interval if you like,
4. save with **"Apply"** or **"OK"**.

**Uninstalling:**

```sh
kpackagetool6 --type Plasma/Applet --remove io.github.codebyado.bahnabfahrten
secret-tool clear service io.github.codebyado.bahnabfahrten account apikey    # deletes the stored key
```

## Usage

- **Open the popup:** click the icon (or press Enter or Space while it has focus).
- **Keep open:** pin button at the top of the popup. While it is on, the popup does not close when
  another window gets the focus. Close it again by clicking the icon. As long as it is open, it keeps
  refreshing at the configured interval.
- **Refresh:** "Refresh" button in the popup. To avoid hammering the API by accident, it is ignored for
  5 seconds after a refresh.
- **Settings:** "Settings" button in the popup, or right-click the widget.
- **Details:** click a row that has an arrow, or press Enter/Space.
- **Interval:** the default is 300 seconds, the minimum 60. When you open the popup the widget reloads
  if the last data is older than the interval, and then at that pace while the popup stays open.

### Errors and messages

| Message | Meaning |
|---|---|
| "Please enter client ID and API key in the settings." | Credentials are missing. |
| "Credentials rejected (HTTP …)" | Client ID or API key are wrong, or the application has not subscribed to "OpenBoards" or "StaDa". |
| "Too many requests (HTTP 429)" | The DB limit was exceeded. Increase the interval. |
| "No connection" / "No response from the DB API after 30 s" | Network problem, or the DB server is unreachable. |
| "No departures in the next hours." | According to the API nothing departs there within the preview (up to twelve hours). |
| "No matching departures … Check your filter." | There are departures, but none matches the filter. |
| "The API key could not be read from the system keyring …" | The password store is locked or unreachable. Enter the key again in the settings. |

## Security and privacy

### What is stored and where

| Data | Location |
|---|---|
| **API key** | In the system's password store (Secret Service, via `secret-tool`), under the attributes `service = io.github.codebyado.bahnabfahrten` and `account = apikey`. |
| Client ID, stop, filters, number, interval | In the Plasma configuration (`~/.config/plasma-org.kde.plasma.desktop-appletsrc`) |

**Fallback:** if `secret-tool` is not installed or the password store cannot be reached (e.g. locked,
prompt unanswered), the key stays **in plain text** in the Plasma configuration. The settings tell you
so. A key that was stored there earlier is moved to the password store on the next start, and removed
from the configuration only after it has been written and read back successfully.

### What the password store protects and what it does not

- **Protects:** the key against accidental disclosure. The configuration file easily ends up in
  backups, dotfile repositories, bug reports or screenshots. Without the key in it, that is harmless.
- **Does not protect:** against programs running under your user account. They can query an unlocked
  password store just like this widget does. It is not a defence against malware.
- If you share your dotfile repository or the file `plasma-org.kde.plasma.desktop-appletsrc`, check
  that no key is left in it (`grep -c "apiKey=." ~/.config/plasma-org.kde.plasma.desktop-appletsrc`
  should print `0`).
- The key reaches `secret-tool` on standard input, not as its argument. It is, however, part of the
  command line of the calling shell (`sh -c`) for a brief moment and is then visible in the process
  list, also to other users of the machine unless the system restricts that (e.g. with `hidepid`).
  This only applies when storing, i.e. when the key is entered or moved. When reading, the key comes
  back through the output of `secret-tool` and is not part of any command line.

### Managing the key

- **Change:** enter a new key in the widget settings and save. If the field stays empty, the stored
  key is kept.
- **Show:** `secret-tool lookup service io.github.codebyado.bahnabfahrten account apikey`
- **Delete:** `secret-tool clear service io.github.codebyado.bahnabfahrten account apikey`
- The entry may not appear in the KDE Wallet manager. This is known and intentional (KDE bug 512712);
  manage it with `secret-tool` instead.

### Network

- The widget talks **only** to `apis.deutschebahn.com` (over HTTPS). There are no other servers, no
  telemetry and no advertising.
- What is sent: client ID and API key (as headers), the stop number (EVA) and, when searching, the
  search text. Client ID and API key belong to your account at the DB API Marketplace, so the DB can
  link requests to your account. As with any internet connection, the server also sees your IP
  address.
- **It only queries while the popup is open** (also when it is pinned with "Keep open"). A closed widget, including its icon in a panel,
  triggers no requests. Each refresh consists of four requests (four times 30 minutes make the two-hour
  preview). If the list is too short, up to 20 more requests (in batches of five, one second apart) load
  the later windows up to twelve hours ahead; those are reused for 20 minutes because the API
  typically delivers no real-time data that far ahead. The 60-second minimum and the pauses between the batches keep the widget
  below the DB limit (10 requests per second).
- The per-minute update of the display (removing departed trains) only works on the data already
  loaded and needs no network.

### Licence and data source

The data comes from Deutsche Bahn (DB API Marketplace). Its use is subject to the terms of use of the
DB API Marketplace and of the respective API, and every user needs their own free DB API account and key.
The widget names the source in its footer. According to the DB, its station data (StaDa) is offered
under CC BY 4.0. The widget itself is licensed under the **GNU General Public License, version 3 or (at your option)
any later version** (GPL-3.0-or-later). The full text is in the file [`LICENSE`](LICENSE).

### Author

ADO. The widget was created **predominantly with the help of AI** (Claude by Anthropic) in a
conversation with the author, who specified the features and tested the result on a real system.
Despite that testing, errors are possible. Reports are welcome.

## Accessibility

The widget was built with screen readers (Orca) and keyboard use in mind and has been tried with Orca.
There may still be gaps, and feedback is welcome.

**Popup**

- The panel icon is a button named "*stop*: show departures". Enter or Space opens the popup. The panel
  itself can be focused with the keyboard (System Settings, Keyboard, Shortcuts, the entry for moving
  focus between panels). Then use Tab or the arrow keys to reach the widget.
- In the popup, **Tab** reaches the **Refresh**, **Settings** and **Keep open** (on/off) buttons. This gets you into the
  settings without a mouse right-click.
- Each departure is read as one sentence, e.g. "Departure at 14:05, expected at 14:09, 4 minutes late,
  line S1, to Freising, platform 3" (in the interface language). A cancellation says "cancelled"
  instead of the time, a punctual train says "on time", and a departure without real-time data says "scheduled".
- **Every departure can be reached with Tab** (also with Up and Down arrow), so you can go through the
  list the same way whether or not there are disruptions.
- The **footer** (last update, hint about too few departures, active filter, source) and the **status
  message** above the list (e.g. an error) can also be reached with Tab and are read out.
- A trip's notes (delay reason etc.) are read as the description. Rows with notes are buttons: Enter or
  Space expands and collapses them, and the state is reported as a toggle (checked or not checked).
  On rows without notes, Enter and Space do nothing.

**Settings**

- All fields have a name and a short description, which Orca reads when you Tab through.
- **Stop search:** type the search text and press **Enter** (or Tab on to the "Search" button and press
  Space). Enter does not close the dialog. The status ("3 matches" etc.) is the next Tab stop, and the
  matches are a list of buttons. Enter or Space chooses a stop. Save with "Apply" or "OK".
- The currently set stop and the hints are separate Tab stops and are read out.

**Appearance**

- Colour is never the only information: delays are shown as a number, cancellations as text and
  struck through.
- Colours and font size follow the Plasma theme (including dark and high-contrast themes) and the
  system font settings.

**Known limitations**

- Status messages and error texts (e.g. "No connection") are not announced automatically by screen
  readers, because Qt cannot do that reliably here. They are readable and reachable with Tab.
- For delay reasons and stop names the DB only supplies German (see below). A screen reader set to
  English then reads them with English pronunciation.

## Languages

The interface is available in **English** (source language) and **German** and follows the system
language. Other languages fall back to English. More translations are possible; see
[`translate/README.md`](translate/README.md) for how.

**Limitation for the DB's own texts:** the widget does not explicitly request a language. The API then
returns German and English, but only for parts of the response (checked on 2026-11-21 for München Hbf):

| Part of the response | Languages |
|---|---|
| General notices (`messages.notes`), transport companies | German, English |
| Delay reasons, quality deviations (e.g. "a coach is missing"), attributes (e.g. bicycle carriage) | German only |
| Stop names | German only |

With an English interface, delay reasons for example stay in German (such as "Reason: Warten auf
Anschlussreisende"). All texts the widget generates itself are translated. If the DB offers more
languages later, they are used automatically.

## Known limitations

- The preview reaches **two hours** ahead, and up to **twelve hours** if a filter leaves too few departures.
  For very infrequent services the list may still contain fewer entries than configured. The footer then
  says how far the preview reaches.
- In practice, the API delivers real-time data (delays) only for roughly the next one to two hours. This is
  an observation, not a guaranteed property of the API. Later departures show their timetable time and
  "scheduled".
- A delay is only as current as the last query. The data is reloaded when you open the popup if it is
  older than the interval, and at any time with the "Refresh" button.
- Fully cancelled trips and replacement services have not yet been tested thoroughly with real data.

## For developers and translators

The folder `translate/` in the source repository contains the translation files and two helper scripts.
They are not part of the installable `.plasmoid` file. It only contains the ready-made translation
file (`.mo`, generated from the `.po` file with `msgfmt`) under `contents/locale/`. How to add a language is described in
[`translate/README.md`](translate/README.md).
