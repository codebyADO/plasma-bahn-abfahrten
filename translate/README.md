# Übersetzungen / Translations

Quellsprache im Code ist Englisch (`i18n("…")`). Die deutsche Übersetzung liegt in `de.po`.
The source language in the code is English (`i18n("…")`). The German translation is in `de.po`.

Neue Sprache hinzufügen / Add a language (z. B. `fr`):

```sh
cd translate
./merge.sh                                  # template.pot aktualisieren
msginit --no-translator -l fr -i template.pot -o fr.po
# fr.po übersetzen (Text-Editor oder Lokalize); Eintrag mit dem Kontext
# "ISO 639-2 language code …" auf den DB-Sprachcode setzen, z. B. "fra" – nur wenn die DB
# diese Sprache liefert, sonst "eng" lassen
./build.sh                                  # erzeugt ../contents/locale/fr/LC_MESSAGES/*.mo
```

Nach Änderungen am Code: `./merge.sh` (aktualisiert `template.pot` und alle `*.po`), danach
fehlende Übersetzungen ergänzen und `./build.sh` ausführen. Benötigt wird `gettext`.

Testen / Test:

```sh
LANGUAGE="de" LANG="de_DE.UTF-8" plasmoidviewer -a /pfad/zu/io.github.codebyado.bahnabfahrten
```

## Einschränkung: Sprache der DB-Texte / Limitation: language of the DB texts

Das Widget fordert bei der DB OpenBoards API keine Sprache an; die API liefert dann Deutsch und
Englisch, soweit vorhanden. Geprüft am 21.11.2026 (Antwort für München Hbf):
The widget does not request a language from the DB OpenBoards API; the API then returns German
and English where available. Checked on 2026-11-21 (response for München Hbf):

| Teil der Antwort / Part of the response                         | Sprachen / Languages |
|-----------------------------------------------------------------|----------------------|
| `messages.notes` (allgemeine Hinweise / general notices)         | deu, eng             |
| `administrations.*.transportCompanies`                          | deu, eng             |
| `messages.risCauseCodes` (Verspätungsgründe / delay reasons)     | nur / only deu       |
| `messages.risQualityDeviations` (z. B. „Ein Wagen fehlt“)        | nur / only deu       |
| `messages.attributes` (z. B. Fahrradmitnahme / bicycle carriage) | nur / only deu       |
| `stopPlaces`, `stations` (Haltestellennamen / stop names)        | nur / only deu       |

Folge: Bei englischer Oberfläche bleiben Verspätungsgründe und Haltestellennamen deutsch
(„Reason: Warten auf Anschlussreisende“). Die Texte, die das Widget selbst erzeugt, sind übersetzt.
Consequence: With an English interface, delay reasons and stop names stay German. The texts that the
widget generates itself are translated.

Die Auswahl erfolgt in `localName()` / `pickLang()` in `contents/code/dbapi.js` anhand der Sprachliste
aus `Tr.qml` (`languages`): bevorzugte Sprache, dann Englisch, dann Deutsch, dann der erste Eintrag.
Liefert die DB später weitere Sprachen, werden sie ohne Codeänderung verwendet. Ein französischer
Übersetzer trägt dazu im Eintrag „ISO 639-2 language code …“ den Code `fra` ein, falls die DB ihn liefert.
Selection happens in `localName()` / `pickLang()` in `contents/code/dbapi.js`, using the language list
from `Tr.qml` (`languages`): preferred language, then English, then German, then the first entry.
If the DB offers more languages later, they are used without code changes.
