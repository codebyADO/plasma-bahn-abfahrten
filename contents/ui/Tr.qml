// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

// Translatable texts needed by dbapi.js and the display.
// The source language is English; translations live under contents/locale (see translate/).
// Important for text extraction: i18n calls must use string literals in double quotes.
QtObject {
    // Language of the DB message texts (delay reasons, notices, stop names).
    // By default the API returns German and English; the order decides which one is preferred.
    // Translators: enter the ISO 639-2 code of your language if the DB offers it, otherwise keep "eng".
    readonly property var languages: {
        const code = i18nc("ISO 639-2 language code for the messages of the DB API (deu = German, eng = English); keep eng if the language is not offered by the DB", "eng")
        return [code, "eng", "deu"]
    }

    // ----- Messages in the departure list (used by dbapi.js) -----
    function reason(text) { return i18n("Reason: %1", text) }
    function notice(text) { return i18n("Notice: %1", text) }
    readonly property string replacementService: i18n("Replacement service")
    function destinationChanged(actual, planned) { return i18n("Destination changed: %1 instead of %2", actual, planned) }
    function platformChanged(actual, planned) { return i18n("Platform changed: %1 instead of %2", actual, planned) }
    function stopCancelled(name) { return i18n("Stop cancelled: %1", name) }
    readonly property string furtherDisruption: i18n("Further disruption possible later on the route")
    function cancelledDestination(name) { return i18n("%1 (cancelled)", name) }

    // ----- Rows -----
    readonly property string onTime: i18n("on time")
    readonly property string scheduled: i18nc("shown instead of 'on time' when the DB has no real-time data for the departure yet", "scheduled")
    readonly property string cancelled: i18n("cancelled")
    function platformShort(p) { return i18nc("abbreviation of platform in the departure list", "Pl. %1", p) }

    // Spoken text of a row for screen readers
    function departureAt(time) { return i18n("Departure at %1", time) }
    function expectedAt(time) { return i18n("expected at %1", time) }
    function minutesLate(n) { return i18np("%1 minute late", "%1 minutes late", n) }
    function lineName(line) { return i18n("line %1", line) }
    function toDestination(name) { return i18n("to %1", name) }
    function platformSpoken(p) { return i18n("platform %1", p) }

    // ----- Error texts -----
    function errorText(code) {
        if (typeof code === "string") return i18n("Error: %1", code)
        if (code === 401 || code === 403) return i18n("Credentials rejected (HTTP %1). Check client ID, API key and subscription.", code)
        if (code === 429) return i18n("Too many requests (HTTP 429). Increase the refresh interval.")
        if (code === 0) return i18n("No connection")
        return i18n("Request failed: HTTP %1", code)
    }
}
