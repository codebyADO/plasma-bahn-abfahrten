# Bahn Abfahrten

*[English version](README.md)*

Ein Widget für KDE Plasma 6, das die nächsten Abfahrten und Verspätungen einer Haltestelle der
Deutschen Bahn anzeigt. Es nutzt die offiziellen Schnittstellen der DB (OpenBoards und StaDa).

> Inoffizielles Projekt. Es ist nicht mit der Deutschen Bahn AG verbunden oder von ihr unterstützt.

Quellcode und Fehlermeldungen: [github.com/codebyADO/plasma-bahn-abfahrten](https://github.com/codebyADO/plasma-bahn-abfahrten)

## Screenshots

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/popup-de-dark.png">
  <img src="docs/screenshots/popup-de-light.png" alt="Popup von Bahn Abfahrten mit Abfahrten, eine Zeile aufgeklappt mit Störungshinweisen" width="677">
</picture>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/config-de-dark.png">
  <img src="docs/screenshots/config-de-light.png" alt="Einstellungen von Bahn Abfahrten" width="600">
</picture>

Die Bilder passen sich dem hellen oder dunklen GitHub-Design an.

## Funktionsübersicht

- **Abfahrtstafel** für eine frei wählbare Haltestelle: geplante Abfahrt, tatsächliche Zeit mit
  Verspätung in Minuten, Linie, Fahrtziel und Gleis.
- **Farben und Text:** Pünktlich ist grün, kleine Verspätung orange, ab 5 Minuten und bei Ausfall rot.
  „planmäßig“ (normale Textfarbe) heißt, dass die API für diese Abfahrt keine Echtzeitdaten liefert.
  Das Widget behauptet dann nicht, der Zug sei pünktlich.
  Ausfälle stehen zusätzlich als Text („fällt aus“) da und die geplante Zeit ist
  durchgestrichen. Die Farbe ist also nie die einzige Information. Geänderte Ziele und Gleise sind
  farbig hervorgehoben.
- **Gekoppelte Züge** (Flügelzüge) mit gleicher Abfahrtszeit und gleichem Gleis, aber verschiedenen
  Zielen, stehen in einer Zeile, z. B. „Freising / München Flughafen Terminal“. Hinweise und
  Verspätung der Teile werden zusammengeführt, und der Filter greift, wenn ein Teil passt.
- **Details zu einer Fahrt:** Zeilen mit Hinweisen (Verspätungsgrund, geändertes Ziel oder Gleis,
  Ersatzverkehr, weitere mögliche Störungen) lassen sich per Klick oder Tastatur auf- und zuklappen.
  Verspätungsgründe zeigt das Widget nur bei Zügen, die mindestens eine Minute zu spät sind oder
  ausfallen. Die DB lässt einen Grund wie „Verspätung aus vorheriger Fahrt“ nämlich oft stehen, wenn
  der Zug die Zeit schon aufgeholt hat.
- **„Offen halten“:** Der Pin-Knopf oben im Popup sorgt dafür, dass das Fenster offen bleibt, wenn
  du in einer anderen Anwendung arbeitest, wie bei der Uhr oder dem Startmenü von Plasma. Die
  Einstellung bleibt gespeichert.
- **Haltestellensuche** in den Einstellungen mit Auswahl aus den Treffern.
- **Filter:** nur bestimmte Linien (z. B. `S1, RB 33`) und/oder nur Züge, die über oder nach bestimmten
  Haltestellen fahren (ein Teil des Namens genügt).
- **Anzahl der Abfahrten** (maximal) und **Aktualisierungsintervall** sind einstellbar.
- **Vorschau von zwei Stunden, bei Bedarf bis zu zwölf:** Das Widget lädt immer die nächsten zwei Stunden.
  Ist die Liste kürzer als eingestellt (meist wegen eines Filters, etwa bei einem Zug, der nur stündlich
  fährt), lädt es automatisch weitere Zeitfenster nach, bis zu zwölf Stunden im Voraus. In der Fußzeile
  steht, bis wann die Vorschau reicht. Bereits abgefahrene Züge verschwinden jede Minute aus der
  Liste, ohne dass dafür neu abgefragt wird.
- **Sparsam mit der API:** Das Widget fragt nur ab, solange das Popup geöffnet ist (siehe
  [Sicherheit und Datenschutz](#sicherheit-und-datenschutz)).
- **Sprachen:** Oberfläche auf Englisch und Deutsch, gewählt nach der Systemsprache.
- **Barrierefrei** für Screenreader und Tastaturbedienung (siehe [Barrierefreiheit](#barrierefreiheit)).

## Voraussetzungen

| Was | Wofür |
|---|---|
| KDE Plasma **6.0 oder neuer** | Das Widget ist ein Plasma-6-Plasmoid. Für Plasma 5 ist es nicht gedacht. |
| Internetverbindung | Abfrage der DB-Schnittstellen |
| **Kostenloser Zugang zur DB API** | Client-ID und API-Key, siehe unten |
| *Optional:* `secret-tool` und ein Passwortspeicher | Damit der API-Key nicht im Klartext liegt (empfohlen) |

### Zugang zur DB API einrichten

1. Auf [developers.deutschebahn.com](https://developers.deutschebahn.com) ein Konto anlegen und anmelden.
2. Dort eine **Anwendung** anlegen.
3. Für die Anwendung die beiden APIs **„OpenBoards“** und **„StaDa“** (Stationsdaten) **abonnieren**.
4. **Client-ID** und **API-Key** der Anwendung notieren. Beide werden in den Widget-Einstellungen
   eingetragen.

Die DB bietet den Zugang nach eigener Angabe kostenlos an. Die Oberfläche des Portals kann sich ändern, die Bezeichnungen
können also leicht abweichen. Die Nutzungsbedingungen und die aktuellen Limits stehen dort.

### Optional: Passwortspeicher für den API-Key

Der API-Key wird, wenn möglich, im Passwortspeicher des Systems abgelegt (z. B. KDE Wallet, GNOME
Keyring oder KeePassXC). Dazu muss das Programm `secret-tool` vorhanden sein. Es gehört zu
`libsecret` bzw. `libsecret-tools`:

| Distribution | Paket (Beispiele) |
|---|---|
| Debian, Ubuntu | `libsecret-tools` |
| Fedora | `libsecret` |
| Arch Linux | `libsecret` |
| openSUSE | `libsecret-tools` |

Auf vielen Systemen ist es schon installiert. Prüfen mit `secret-tool --version`. Fehlt es, funktioniert
das Widget trotzdem, der Key liegt dann aber im Klartext in der Plasma-Konfiguration (siehe
[Sicherheit und Datenschutz](#sicherheit-und-datenschutz)). Die Einstellungen zeigen unter dem
Feld „API key“ an, welcher Fall gerade zutrifft.

## Installation

### Über den KDE Store (am einfachsten)

1. Rechtsklick auf Desktop oder Panel, **„Miniprogramme hinzufügen oder verwalten“**.
2. Im Fenster „Miniprogramme“ auf **„Neue holen …“** klicken (Plasma vor 6.2: **„Neue Miniprogramme holen …“**), dann
   auf **„Neue Miniprogramme herunterladen“**.
3. Nach **„Bahn Abfahrten“** suchen und auf **„Installieren“** klicken.

Das Widget gibt es auch auf der Store-Seite: <https://store.kde.org/p/2382928/>

### Mit Datei oder Ordner

Entweder mit der heruntergeladenen `.plasmoid`-Datei (`kpackagetool6 --type Plasma/Applet --install <Datei>.plasmoid`,
für ein Update `--upgrade` statt `--install`) oder aus dem entpackten Ordner: Im Ordner, der
`io.github.codebyado.bahnabfahrten` enthält, ausführen:

```sh
# Erstinstallation
kpackagetool6 --type Plasma/Applet --install io.github.codebyado.bahnabfahrten

# Aktualisieren auf eine neue Version
kpackagetool6 --type Plasma/Applet --upgrade io.github.codebyado.bahnabfahrten
```

### Das Widget hinzufügen

Rechtsklick auf Desktop oder Panel, **„Miniprogramme hinzufügen oder verwalten“**,
dort nach **„Bahn Abfahrten“** suchen und auf den Desktop oder ins Panel ziehen.

Nach einem Update zeigt Plasma manchmal noch die alte Version. Dann hilft ein Neustart der Shell:

```sh
plasmashell --replace &
```

**Einrichten:** Beim ersten Start meldet das Widget, dass Client-ID und API-Key fehlen. Rechtsklick
auf das Widget, **„Konfigurieren …“** (oder die Schaltfläche „Einstellungen“ im Popup), dann

1. Client-ID und API-Key eintragen,
2. die Haltestelle suchen und aus den Treffern auswählen,
3. bei Bedarf Filter, Anzahl und Intervall einstellen,
4. mit **„Anwenden“** oder **„OK“** speichern.

**Deinstallieren:**

```sh
kpackagetool6 --type Plasma/Applet --remove io.github.codebyado.bahnabfahrten
secret-tool clear service io.github.codebyado.bahnabfahrten account apikey    # löscht den gespeicherten Key
```

## Bedienung

- **Popup öffnen:** Klick auf das Symbol (bzw. Enter oder Leertaste, wenn es den Fokus hat).
- **Offen halten:** Pin-Knopf oben im Popup. Ist er an, schließt das Popup nicht mehr, wenn ein anderes
  Fenster den Fokus bekommt. Geschlossen wird es dann erneut per Klick auf das Symbol. Solange es offen
  ist, wird im eingestellten Intervall weiter aktualisiert.
- **Aktualisieren:** Schaltfläche „Aktualisieren“ im Popup. Damit niemand die API versehentlich überlastet,
  wird sie nach einer Aktualisierung 5 Sekunden lang ignoriert.
- **Einstellungen:** Schaltfläche „Einstellungen“ im Popup oder Rechtsklick auf das Widget.
- **Details:** Auf eine Zeile mit Pfeil klicken oder Enter/Leertaste drücken.
- **Intervall:** Voreingestellt sind 300 Sekunden, mindestens 60. Das Widget lädt beim Öffnen des
  Popups neu, wenn die letzten Daten älter als das Intervall sind, und dann in diesem Takt, solange
  das Popup offen bleibt.

### Fehler und Meldungen

| Meldung | Bedeutung |
|---|---|
| „Bitte Client-ID und API-Key in den Einstellungen eintragen.“ | Zugangsdaten fehlen. |
| „Zugangsdaten abgelehnt (HTTP …)“ | Client-ID oder API-Key stimmen nicht, oder die Anwendung hat „OpenBoards“ bzw. „StaDa“ nicht abonniert. |
| „Zu viele Anfragen (HTTP 429)“ | Das Limit der DB wurde überschritten. Intervall erhöhen. |
| „Keine Verbindung“ / „Keine Antwort der DB-API nach 30 s“ | Netzwerkproblem oder DB-Server nicht erreichbar. |
| „Keine Abfahrten in den nächsten Stunden.“ | In der Vorschau (bis zu zwölf Stunden) fährt dort laut API nichts. |
| „Keine passenden Abfahrten … Filter prüfen.“ | Es gibt Abfahrten, aber keine passt zum Filter. |
| „Der API-Key konnte nicht aus dem Passwortspeicher … gelesen werden“ | Passwortspeicher gesperrt oder nicht erreichbar. Key in den Einstellungen neu eintragen. |

## Sicherheit und Datenschutz

### Was gespeichert wird und wo

| Daten | Ort |
|---|---|
| **API-Key** | Im Passwortspeicher des Systems (Secret Service, über `secret-tool`). Dort liegt er unter den Attributen `service = io.github.codebyado.bahnabfahrten` und `account = apikey`. |
| Client-ID, Haltestelle, Filter, Anzahl, Intervall | In der Plasma-Konfiguration (`~/.config/plasma-org.kde.plasma.desktop-appletsrc`) |

**Fallback:** Ist `secret-tool` nicht installiert oder der Passwortspeicher nicht erreichbar (z. B. gesperrt,
Dialog unbeantwortet), bleibt der Key **im Klartext** in der Plasma-Konfiguration. Die Einstellungen
weisen darauf hin. Ein früher dort gespeicherter Key wird beim nächsten Start in den Passwortspeicher
verschoben und erst nach erfolgreichem Schreiben und Zurücklesen aus der Konfiguration gelöscht.

### Was der Passwortspeicher schützt und was nicht

- **Schützt:** Den Key vor versehentlicher Weitergabe. Die Konfigurationsdatei landet leicht in
  Backups, Dotfile-Repositories, Fehlerberichten oder Screenshots. Ohne Key darin ist das
  unkritisch.
- **Schützt nicht:** Vor Programmen, die unter deinem Benutzerkonto laufen. Sie können einen entsperrten
  Passwortspeicher genauso abfragen wie dieses Widget. Er ersetzt keinen Schutz vor Schadsoftware.
- Wer sein Dotfile-Repository oder die Datei `plasma-org.kde.plasma.desktop-appletsrc` weitergibt,
  sollte prüfen, ob dort noch ein Key steht (`grep -c "apiKey=." ~/.config/plasma-org.kde.plasma.desktop-appletsrc`
  sollte `0` ausgeben).
- Der Key geht an `secret-tool` über die Standardeingabe und nicht als dessen Argument. Er steht aber
  für einen kurzen Moment in der Kommandozeile der aufrufenden Shell (`sh -c`) und ist dann in der
  Prozessliste sichtbar, auch für andere Benutzer des Rechners, sofern das System das nicht
  einschränkt (z. B. mit `hidepid`). Das gilt nur beim Speichern, also beim Eintragen oder Verschieben
  des Keys. Beim Lesen kommt der Key über die Ausgabe von `secret-tool` und steht nicht in einer
  Kommandozeile.

### Den Key verwalten

- **Ändern:** In den Widget-Einstellungen einen neuen Key eintragen und speichern. Bleibt das Feld
  leer, wird der gespeicherte Key beibehalten.
- **Anzeigen:** `secret-tool lookup service io.github.codebyado.bahnabfahrten account apikey`
- **Löschen:** `secret-tool clear service io.github.codebyado.bahnabfahrten account apikey`
- Der Eintrag erscheint in der KDE-Wallet-Verwaltung möglicherweise nicht. Das ist bekannt und
  gewollt (KDE-Fehlermeldung 512712), die Verwaltung geht dann über `secret-tool`.

### Netzwerk

- Das Widget spricht **nur** mit `apis.deutschebahn.com` (per HTTPS). Es gibt keine weiteren Server,
  keine Telemetrie und keine Werbung.
- Gesendet werden Client-ID und API-Key (als Kopfzeilen), die Haltestellennummer (EVA) und beim
  Suchen der Suchtext. Client-ID und API-Key gehören zu deinem Konto beim DB API Marketplace, die
  DB kann Anfragen damit also deinem Konto zuordnen. Wie bei jeder Internetverbindung sieht der
  Server außerdem deine IP-Adresse.
- **Es wird nur abgefragt, solange das Popup geöffnet ist** (auch wenn es mit „Offen halten“ angeheftet ist). Ein geschlossenes Widget, auch ein
  Symbol im Panel, löst keine Abfragen aus. Jede Aktualisierung besteht aus vier Anfragen (viermal
  30 Minuten ergeben die zwei Stunden Vorschau). Ist die Liste zu kurz, laden bis zu 20 weitere
  Anfragen (in Gruppen zu fünf, im Abstand von einer Sekunde) die späteren Zeitfenster bis zwölf Stunden
  im Voraus. Diese werden 20 Minuten lang wiederverwendet, weil die API so weit voraus in der Regel
  keine Echtzeitdaten liefert. Das Minimum von 60 Sekunden und die Pausen zwischen den Gruppen halten das Widget unter dem
  Limit der DB (10 Anfragen pro Sekunde).
- Die minütliche Aktualisierung der Anzeige (abgefahrene Züge entfernen) rechnet nur mit den schon
  geladenen Daten und braucht kein Netz.

### Lizenz und Datenquelle

Die Daten stammen von der Deutschen Bahn (DB API Marketplace). Ihre Nutzung unterliegt den
Nutzungsbedingungen des DB API Marketplace und der jeweiligen API, und jeder Nutzer braucht einen
eigenen kostenlosen DB-API-Zugang mit eigenem Key. Das Widget nennt die Quelle in der Fußzeile. Laut
DB werden die Stationsdaten (StaDa) unter CC BY 4.0 angeboten. Das Widget selbst steht unter der **GNU General Public License, Version 3 oder (nach Wahl) jeder
späteren Version** (GPL-3.0-or-later). Den vollständigen Text enthält die Datei [`LICENSE`](LICENSE).

### Autor

ADO. Das Widget wurde **überwiegend mit Hilfe von KI** (Claude von Anthropic) in einem Gespräch mit
dem Autor erstellt. Der Autor hat die Funktionen vorgegeben und das Ergebnis auf einem echten System
getestet. Trotzdem sind Fehler möglich, Rückmeldungen sind willkommen.

## Barrierefreiheit

Das Widget wurde mit Blick auf Screenreader (Orca) und Tastaturbedienung gebaut und mit Orca
ausprobiert. Es kann aber Lücken geben. Rückmeldungen sind willkommen.

**Popup**

- Das Panel-Symbol ist eine Schaltfläche mit dem Namen „*Haltestelle*: Abfahrten anzeigen“. Enter oder
  Leertaste öffnen das Popup. Das Panel selbst lässt sich per Tastatur fokussieren (Systemeinstellungen,
  Tastatur, Kurzbefehle, Eintrag zum Wechseln des Panel-Fokus). Danach mit Tab oder den Pfeiltasten zum
  Widget.
- Im Popup erreichst du mit **Tab** die Schaltflächen **Aktualisieren**, **Einstellungen** und **Offen halten** (ein/aus). So kommst du in die
  Einstellungen, ohne mit der Maus rechtsklicken zu müssen.
- Jede Abfahrt wird als ein Satz vorgelesen, z. B. „Abfahrt um 14:05 Uhr, voraussichtlich 14:09 Uhr,
  4 Minuten Verspätung, Linie S1, nach Freising, Gleis 3“ (in der Sprache der Oberfläche). Bei
  Ausfall steht „fällt aus“ statt der Zeit, bei Pünktlichkeit „pünktlich“, bei einer Abfahrt ohne Echtzeitdaten „planmäßig“.
- **Alle Abfahrten sind mit Tab erreichbar** (auch mit Pfeil nach oben und unten). Du kannst die Liste
  also immer gleich durchgehen, egal ob es Störungen gibt.
- Auch die **Fußzeile** (Stand, Hinweis auf zu wenige Abfahrten, aktiver Filter, Quelle) und die
  **Statusmeldung** über der Liste (z. B. Fehler) sind mit Tab erreichbar und werden vorgelesen.
- Hinweise einer Fahrt (Verspätungsgrund usw.) werden als Beschreibung mitgelesen. Zeilen mit Hinweisen
  sind Schaltflächen: Enter oder Leertaste klappt sie auf und zu, und der Zustand wird als Schalter
  (markiert oder nicht markiert) gemeldet. Bei Zeilen ohne Hinweise tun Enter und Leertaste nichts.

**Einstellungen**

- Alle Felder haben einen Namen und eine kurze Beschreibung, die Orca beim Tab-Durchgang vorliest.
- **Haltestellensuche:** Suchtext eingeben und **Enter** drücken (oder zur Schaltfläche „Suchen“
  weitertabben und Leertaste drücken). Enter schließt den Dialog nicht. Der Status („3 Treffer“ usw.) steht
  danach als nächste Tab-Station, und die Treffer sind eine Liste aus Schaltflächen. Enter oder Leertaste
  wählt eine Haltestelle aus. Gespeichert wird mit „Anwenden“ oder „OK“.
- Aktuell eingestellte Haltestelle und Hinweise sind eigene Tab-Stationen und werden vorgelesen.

**Darstellung**

- Farbe ist nie die einzige Information: Verspätungen stehen als Zahl da, Ausfälle als Text und
  durchgestrichen.
- Farben und Schriftgröße folgen dem Plasma-Design (auch Dunkel und Kontrast-Themen) und den
  Systemeinstellungen für Schriften.

**Bekannte Einschränkungen**

- Statusmeldungen und Fehlertexte (z. B. „Keine Verbindung“) werden von Screenreadern nicht
  automatisch angesagt, weil Qt das hier nicht zuverlässig kann. Sie sind aber lesbar und per Tab
  erreichbar.
- Bei Verspätungsgründen und Haltestellennamen liefert die DB nur Deutsch (siehe unten). Ein englisch
  eingestellter Screenreader liest sie dann mit englischer Aussprache vor.

## Sprachen

Die Oberfläche ist auf **Englisch** (Quellsprache) und **Deutsch** verfügbar und richtet sich nach der
Systemsprache. Andere Sprachen fallen auf Englisch zurück. Weitere Übersetzungen sind möglich, die
Anleitung steht in [`translate/README.md`](translate/README.md).

**Einschränkung bei den Texten der DB:** Das Widget fordert die Sprache nicht ausdrücklich an. Die API
liefert dann Deutsch und Englisch, aber nur für Teile der Antwort (geprüft am 21.11.2026 für
München Hbf):

| Teil der Antwort | Sprachen |
|---|---|
| Allgemeine Hinweise (`messages.notes`), Verkehrsunternehmen | Deutsch, Englisch |
| Verspätungsgründe, Qualitätsabweichungen (z. B. „Ein Wagen fehlt“), Merkmale (z. B. Fahrradmitnahme) | nur Deutsch |
| Haltestellennamen | nur Deutsch |

Bei englischer Oberfläche bleiben also z. B. Verspätungsgründe deutsch (etwa „Reason: Warten auf
Anschlussreisende“). Alle Texte, die das Widget selbst erzeugt, sind übersetzt. Liefert die DB später
weitere Sprachen, werden sie automatisch genutzt.

## Bekannte Einschränkungen

- Die Vorschau reicht **zwei Stunden** voraus, bei zu wenigen Abfahrten durch einen Filter bis zu **zwölf
  Stunden**. Bei sehr seltenen Verbindungen kann die Liste trotzdem weniger Einträge enthalten als
  eingestellt. Die Fußzeile sagt dann, bis wann die Vorschau reicht.
- Nach bisherigen Beobachtungen liefert die API Echtzeitdaten (Verspätungen) nur für etwa die nächsten ein
  bis zwei Stunden. Das ist eine Beobachtung und keine zugesicherte Eigenschaft der API. Spätere
  Abfahrten zeigen die Fahrplanzeit und „planmäßig“.
- Die Verspätung ist so aktuell wie die letzte Abfrage. Beim Öffnen des Popups werden die Daten neu
  geladen, wenn sie älter als das Intervall sind, und mit der Schaltfläche „Aktualisieren“ jederzeit.
- Ausfälle ganzer Fahrten und Ersatzverkehr sind noch nicht mit echten Daten ausführlich getestet.

## Für Entwickler und Übersetzer

Der Ordner `translate/` im Quell-Repository enthält die Übersetzungsdateien und zwei Hilfsskripte. Sie
gehören nicht zur installierbaren `.plasmoid`-Datei. Sie enthält nur die fertige Übersetzungsdatei
(`.mo`, mit `msgfmt` aus der `.po`-Datei erzeugt) unter `contents/locale/`. Wie man eine Sprache hinzufügt, steht in [`translate/README.md`](translate/README.md).
