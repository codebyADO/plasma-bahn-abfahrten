// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

import "../code/dbapi.js" as Api

KCM.SimpleKCM {
    id: page

    property alias cfg_clientId: clientField.text
    property alias cfg_apiKey: keyField.text
    property string cfg_stopEva
    property string cfg_stopName
    property alias cfg_maxResults: resultsSpin.value
    property alias cfg_refreshSeconds: refreshSpin.value
    property alias cfg_filterLines: filterLinesField.text
    property alias cfg_filterStops: filterStopsField.text
    property string cfg_clientIdDefault
    property string cfg_apiKeyDefault
    property string cfg_stopEvaDefault
    property string cfg_stopNameDefault
    property int cfg_maxResultsDefault
    property int cfg_refreshSecondsDefault
    property string cfg_filterLinesDefault
    property string cfg_filterStopsDefault

    property var foundStations: []
    property string searchStatus: ""
    property var searchRequest: null        // running station search (XMLHttpRequest)

    // API key in the system keyring (secret-tool): "checking" | "found" | "notfound" | "unavailable" | "error"
    property string keyState: "checking"
    property string storedKey: ""

    SecretStore { id: secrets }
    Tr { id: tr }

    // Plain text that can be reached with Tab so screen readers read it while tabbing through.
    // Without focus it would be skipped.
    component InfoLabel: QQC2.Label {
        activeFocusOnTab: true
        wrapMode: Text.WordWrap
        Accessible.role: Accessible.StaticText
        Accessible.name: text
        Rectangle {
            anchors.fill: parent
            anchors.margins: -2
            visible: parent.activeFocus
            color: "transparent"
            border.width: 1
            border.color: Kirigami.Theme.focusColor
            radius: 2
        }
    }

    Component.onCompleted: {
        secrets.lookup(function (status, value) {
            page.storedKey = value
            page.keyState = status === "ok" ? "found"
                          : (status === "notfound" ? "notfound"
                          : (status === "unavailable" ? "unavailable" : "error"))
        })
    }

    readonly property string keyHint: {
        switch (keyState) {
        case "found":
            return i18n("Stored in the system keyring (e.g. KDE Wallet). Leave the field empty to keep the key.")
        case "unavailable":
            return i18n("“secret-tool” was not found. The key will be stored in the Plasma configuration (plain text). To use the system keyring, install the package libsecret-tools (or libsecret).")
        case "notfound":
        case "error":
            return i18n("The key will be stored in the system keyring. If the keyring is not reachable, it stays in the Plasma configuration (plain text).")
        default:
            return ""
        }
    }

    // Second safeguard: an Enter that the search field's own handler did not accept must not close
    // the dialog (Plasma's configuration window confirms with "OK" on Enter).
    Keys.onReturnPressed: function (event) { page.enterPressed(event) }
    Keys.onEnterPressed: function (event) { page.enterPressed(event) }

    function enterPressed(event) {
        if (searchField.activeFocus) {
            event.accepted = true
            search()
        } else {
            event.accepted = false      // other fields: normal behaviour (confirm the dialog)
        }
    }

    function search() {
        const q = searchField.text.trim()
        if (!q) return
        const key = keyField.text || storedKey
        if (!clientField.text || !key) {
            searchStatus = i18n("Please enter client ID and API key first.")
            return
        }
        // A newer search replaces a running one; the old request must not overwrite the new result
        const previous = searchRequest
        searchRequest = null
        if (previous) {
            try { previous.abort() } catch (e) { /* already finished */ }
        }
        searchStatus = i18n("Searching …")
        foundStations = []
        const request = Api.searchStations(q, clientField.text, key,
            function (list) {
                if (page.searchRequest !== request) return
                page.foundStations = list
                page.searchStatus = list.length ? i18np("%1 match. Please choose one.", "%1 matches. Please choose one.", list.length)
                                                : i18n("No stop found.")
            },
            function (code) {
                if (page.searchRequest !== request) return
                page.searchStatus = tr.errorText(code)
            })
        searchRequest = request
    }

    Kirigami.FormLayout {
        InfoLabel {
            Kirigami.FormData.label: i18n("Access:")
            Layout.maximumWidth: Kirigami.Units.gridUnit * 24
            text: i18n("Available free of charge at developers.deutschebahn.com\n(create an application and subscribe to “OpenBoards” and “StaDa”)")
            opacity: 0.7
        }
        QQC2.TextField {
            id: clientField
            Kirigami.FormData.label: i18n("Client ID:")
            Accessible.name: i18n("Client ID")
            Layout.minimumWidth: Kirigami.Units.gridUnit * 18
        }
        QQC2.TextField {
            id: keyField
            Kirigami.FormData.label: i18n("API key:")
            Accessible.name: i18n("API key")
            echoMode: TextInput.Password
            placeholderText: page.keyState === "found" ? i18n("••••••••  (stored in the system keyring)") : ""
            Accessible.description: page.keyHint
            Layout.minimumWidth: Kirigami.Units.gridUnit * 18
        }
        InfoLabel {
            visible: page.keyHint !== ""
            text: page.keyHint
            opacity: 0.8
            Layout.maximumWidth: Kirigami.Units.gridUnit * 24
        }

        Kirigami.Separator { Kirigami.FormData.isSection: true }

        RowLayout {
            Kirigami.FormData.label: i18n("Search stop:")
            Kirigami.FormData.buddyFor: searchField     // the label belongs to the text field, not to the row
            QQC2.TextField {
                id: searchField
                Accessible.name: i18n("Search stop")
                Accessible.description: i18n("Currently set: %1. Enter a name and press Enter or click Search.", page.cfg_stopName)
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
                // Enter must be consumed here, otherwise the settings dialog closes
                Keys.onReturnPressed: function (event) { page.search(); event.accepted = true }
                Keys.onEnterPressed: function (event) { page.search(); event.accepted = true }
            }
            QQC2.Button {
                text: i18n("Search")
                icon.name: "edit-find"
                onClicked: page.search()
                Keys.onReturnPressed: function (event) { page.search(); event.accepted = true }
                Keys.onEnterPressed: function (event) { page.search(); event.accepted = true }
            }
        }
        InfoLabel {
            visible: page.searchStatus !== ""
            text: page.searchStatus
            opacity: 0.8
        }
        // Matches as buttons instead of a dropdown: Tab moves from match to match,
        // Space or Enter selects, and screen readers read out every match.
        ColumnLayout {
            Kirigami.FormData.label: i18n("Matches:")
            Kirigami.FormData.labelAlignment: Qt.AlignTop
            visible: page.foundStations.length > 0

            Repeater {
                model: page.foundStations
                delegate: QQC2.ItemDelegate {
                    id: hit
                    required property var modelData

                    Layout.fillWidth: true
                    Layout.minimumWidth: Kirigami.Units.gridUnit * 18
                    text: modelData.name + " (" + modelData.eva + ")"
                    highlighted: modelData.eva === page.cfg_stopEva
                    font.bold: highlighted
                    // Outside a ListView an ItemDelegate does not take keyboard focus by default
                    focusPolicy: Qt.StrongFocus
                    activeFocusOnTab: true
                    // still a button for screen readers
                    Accessible.role: Accessible.Button
                    Accessible.name: highlighted ? i18n("%1, currently selected", text) : text

                    function choose() {
                        page.cfg_stopEva = modelData.eva
                        page.cfg_stopName = modelData.name
                        page.searchStatus = i18n("“%1” selected. Save with “Apply” or “OK”.", modelData.name)
                    }
                    onClicked: choose()
                    Keys.onReturnPressed: function (event) { hit.choose(); event.accepted = true }
                    Keys.onEnterPressed: function (event) { hit.choose(); event.accepted = true }
                }
            }
        }
        InfoLabel {
            Kirigami.FormData.label: i18n("Current:")
            text: page.cfg_stopName + " (" + page.cfg_stopEva + ")"
            font.bold: true
            Accessible.name: i18n("Current stop: %1", text)
        }

        Kirigami.Separator { Kirigami.FormData.isSection: true }

        QQC2.TextField {
            id: filterLinesField
            Kirigami.FormData.label: i18n("Only these lines:")
            Accessible.name: i18n("Only these lines")
            Accessible.description: i18n("Separate several lines with commas; empty means all")
            placeholderText: i18n("e.g. S1, RB 33 (empty = all)")
            Layout.minimumWidth: Kirigami.Units.gridUnit * 18
        }
        QQC2.TextField {
            id: filterStopsField
            Kirigami.FormData.label: i18n("Only trains via/to:")
            Accessible.name: i18n("Only trains via or to")
            Accessible.description: i18n("Separate several stops with commas; part of a name is enough; empty means all")
            placeholderText: i18n("e.g. München Hbf, Freising (empty = all)")
            Layout.minimumWidth: Kirigami.Units.gridUnit * 18
        }
        InfoLabel {
            text: i18n("Separate several entries with commas. For stops, part of the name is enough.")
            opacity: 0.8
            Layout.maximumWidth: Kirigami.Units.gridUnit * 24
        }

        Kirigami.Separator { Kirigami.FormData.isSection: true }

        QQC2.SpinBox {
            id: resultsSpin
            Kirigami.FormData.label: i18n("Number of departures (max.):")
            Accessible.name: i18n("Number of departures, maximum")
            from: 1
            to: 30
        }
        QQC2.SpinBox {
            id: refreshSpin
            Kirigami.FormData.label: i18n("Refresh (sec.):")
            Accessible.name: i18n("Refresh interval in seconds")
            from: 60
            to: 3600
            stepSize: 30
        }
        InfoLabel {
            text: i18n("At least 60 s. Each refresh sends at least 4 requests to the DB API, more if a filter leaves too few departures (limit: 10 per second).")
            opacity: 0.8
            Layout.maximumWidth: Kirigami.Units.gridUnit * 24
        }
    }
}
