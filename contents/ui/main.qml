// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

import "../code/dbapi.js" as Api

PlasmoidItem {
    id: root

    readonly property string eva: Plasmoid.configuration.stopEva
    readonly property string stopName: Plasmoid.configuration.stopName
    // Refresh: at least 60 s; each refresh is 4 requests, plus up to 20 more for later windows when a filter
    // leaves too few departures (API limit: 10 per second)
    readonly property int minRefreshSeconds: 60
    readonly property int refreshMs: Math.max(minRefreshSeconds, Plasmoid.configuration.refreshSeconds) * 1000
    readonly property bool filterActive: Plasmoid.configuration.filterLines.trim() !== ""
                                         || Plasmoid.configuration.filterStops.trim() !== ""

    property var departures: []
    property string statusText: i18n("Loading …")
    property string updatedAt: ""
    property bool loading: false
    property double lastRefresh: 0
    property var rawData: null          // last loaded OpenBoards responses (one per time window)
    property int generation: 0          // incremented on every refresh; responses of older refreshes are discarded
    property var activeRequests: []
    property var expandedKeys: ({})     // expanded rows, key: time|line|destination
    property string apiKey: ""          // effective API key (memory only), from the keyring or the configuration
    property var horizon: null          // end of the loaded preview (Date)
    // Later time windows (after the first 2 hours), loaded only if the list is too short. No real-time data
    // exists that far ahead, so they are reused for FAR_TTL_MS instead of being fetched on every refresh.
    property var farResponses: []       // responses of windows 4, 5, … (in order)
    property double farAnchor: 0         // base time the later windows are aligned to (0 = nothing cached)
    property double farFetchedAt: 0
    property bool keyLoading: false
    property bool keyChecked: false     // key lookup at startup finished (avoids a brief flash of "configuration required")
    property string keyProblem: ""      // hint in case the key could not be read from the keyring

    SecretStore { id: secrets }
    Tr { id: tr }

    Plasmoid.icon: Qt.resolvedUrl("train.svg")

    // If credentials are missing, Plasma itself shows a message with a "Settings" button
    Plasmoid.configurationRequired: keyChecked && (Plasmoid.configuration.clientId === "" || apiKey === "")

    toolTipMainText: stopName || i18n("Bahn Abfahrten")
    toolTipSubText: updatedAt ? i18n("Updated: %1", updatedAt) : ""

    // "Keep open": when pinned, the popup does not close when another window gets the focus
    // (same mechanism as in the Plasma clock and Kickoff)
    Binding {
        target: root
        property: "hideOnWindowDeactivate"
        value: !Plasmoid.configuration.pin
        restoreMode: Binding.RestoreBinding
    }

    // Always open as a popup on click (also on the desktop) so that "open" is unambiguous
    preferredRepresentation: compactRepresentation

    // ---------- API key ----------
    // The key lives in the system keyring (secret-tool). It is only in the Plasma configuration
    // if the keyring is unavailable (fallback) or the key has just been entered.

    // Take the key from the configuration and, if possible, move it to the keyring
    function adoptConfigKey() {
        const k = Plasmoid.configuration.apiKey
        if (!k) return                      // empty: e.g. after it was moved to the keyring
        keyChecked = true
        apiKey = k
        keyProblem = ""
        invalidate()
        secrets.save(k, function (status) {
            if (status === "ok") {
                if (Plasmoid.configuration.apiKey === k) Plasmoid.configuration.apiKey = ""
            } else {
                console.warn("Bahn Abfahrten: API key stays in the Plasma configuration (keyring: " + status + ")")
            }
        })
    }

    function loadStoredKey() {
        keyLoading = true
        secrets.lookup(function (status, value) {
            keyLoading = false
            root.keyChecked = true
            if (!root.apiKey) {             // not if a key from the configuration arrived in the meantime
                if (status === "ok") {
                    root.apiKey = value
                    root.keyProblem = ""
                } else if (status === "notfound") {
                    root.keyProblem = ""
                } else {
                    root.keyProblem = i18n("The API key could not be read from the system keyring (%1). Please enter it again in the settings.", status)
                }
            }
            root.invalidate()
        })
    }

    Component.onCompleted: {
        if (Plasmoid.configuration.apiKey) adoptConfigKey()
        else loadStoredKey()
    }

    // ---------- Fetching ----------

    // Abort running requests; their responses are ignored through `generation`
    function cancelPending() {
        generation++
        pauseTimer.stop()
        pauseTimer.action = null
        const old = activeRequests
        activeRequests = []
        for (const xhr of old) {
            try { xhr.abort() } catch (e) { /* bereits beendet */ }
        }
        loading = false
        watchdog.stop()
    }

    function resetFar() {
        farResponses = []
        farAnchor = 0
        farFetchedAt = 0
    }

    // Fetch the windows from..to-1 (aligned to baseMs) in parallel.
    // done(results, failure) after all have answered; failure is null or the first error (HTTP code or text).
    function fetchBatch(gen, stop, baseMs, from, to, done, progress) {
        const n = to - from
        const results = new Array(n)
        let pending = n
        let failure = null
        function answered() {
            if (gen !== root.generation) return     // aborted or replaced by a newer refresh
            pending--
            if (progress) progress(n - pending, n)
            if (pending === 0) done(results, failure)
        }
        const reqs = []
        for (let k = 0; k < n; k++) {
            const idx = k
            reqs.push(Api.fetchWindow(stop, Api.windowStart(baseMs, from + idx), Plasmoid.configuration.clientId, root.apiKey,
                function (resp) { results[idx] = resp; answered() },
                function (code) { if (failure === null) failure = code; answered() }))
        }
        if (gen === generation && loading) activeRequests = reqs
    }

    // force=true (Refresh button) bypasses the throttling to the configured interval.
    function refresh(force) {
        const cfg = Plasmoid.configuration
        const minAge = refreshMs - 1000
        if (!force && (loading || Date.now() - lastRefresh < minAge)) return
        if (force && Date.now() - lastRefresh < 5000) return     // protection against repeated clicks on "Refresh"
        if (!cfg.clientId || !apiKey) {
            statusText = keyLoading ? i18n("Loading API key …")
                       : (keyProblem || i18n("Please enter client ID and API key in the settings."))
            return
        }
        if (!eva) {
            statusText = i18n("No stop selected")
            return
        }

        cancelPending()
        lastRefresh = Date.now()
        const gen = generation
        const stop = eva
        const now = lastRefresh
        const nearTotal = Api.WINDOW_COUNT
        let nearData = []
        if (farAnchor !== 0 && now - farFetchedAt > Api.FAR_TTL_MS) resetFar()

        loading = true
        watchdog.restart()
        if (departures.length === 0) statusText = i18n("Loading … (%1/%2)", 0, nearTotal)

        function finishLoading(rebuildAfter) {
            if (gen !== root.generation) return
            root.loading = false
            root.activeRequests = []
            watchdog.stop()
            if (rebuildAfter) root.rebuild()       // final status text (the list may stay empty)
        }

        // Show what has been loaded so far
        function publish() {
            root.rawData = nearData.concat(root.farResponses)
            let end = Api.windowsEnd(now, nearTotal)
            if (root.farResponses.length > 0) {
                const farEnd = Api.windowsEnd(root.farAnchor, nearTotal + root.farResponses.length)
                if (farEnd > end) end = farEnd
            }
            root.horizon = end
            root.updatedAt = Qt.formatTime(new Date(), "hh:mm:ss")
            root.rebuild()
        }

        // Too few departures (typically because of a filter): load further windows, up to 12 hours ahead
        function extend() {
            if (gen !== root.generation) return
            const farTotal = Api.MAX_WINDOWS - nearTotal
            if (root.departures.length >= cfg.maxResults || root.farResponses.length >= farTotal) {
                finishLoading(true)
                return
            }
            if (root.farAnchor === 0) {
                root.farAnchor = now
                root.farFetchedAt = now
            }
            const from = nearTotal + root.farResponses.length
            const to = Math.min(from + Api.FAR_BATCH, Api.MAX_WINDOWS)
            watchdog.restart()
            root.fetchBatch(gen, stop, root.farAnchor, from, to, function (results, failure) {
                if (failure !== null) {        // keep what we have; the footer shows how far the preview reaches
                    finishLoading(true)
                    return
                }
                root.farResponses = root.farResponses.concat(results)
                publish()
                root.pause(extend)
            })
        }

        fetchBatch(gen, stop, now, 0, nearTotal, function (results, failure) {
            if (failure !== null) {
                finishLoading(false)
                root.statusText = tr.errorText(failure)
                return
            }
            nearData = results
            publish()
            root.pause(extend)
        }, function (answered, total) {
            if (root.departures.length === 0) root.statusText = i18n("Loading … (%1/%2)", answered, total)
        })
    }

    // Short pause between batches (API limit: 10 requests per second)
    function pause(action) {
        pauseTimer.action = action
        pauseTimer.restart()
    }
    Timer {
        id: pauseTimer
        interval: 1000
        property var action: null
        onTriggered: {
            const a = action
            action = null
            if (a) a()
        }
    }

    // Rebuild the list from the last loaded data (no network), e.g. after a filter change
    function rebuild() {
        if (!rawData) return
        const cfg = Plasmoid.configuration
        try {
            departures = Api.buildDepartures(rawData, {
                nowMs: Date.now(),
                maxResults: cfg.maxResults,
                lines: Api.parseList(cfg.filterLines),
                stops: Api.parseList(cfg.filterStops),
                tr: tr,
                langs: tr.languages
            })
            const alive = {}
            for (const d of departures) alive[d.planned.getTime() + "|" + d.line + "|" + d.direction] = true
            // forget expanded rows that are no longer in the list
            const kept = {}
            let dropped = false
            for (const k in expandedKeys) {
                if (alive[k]) kept[k] = true
                else dropped = true
            }
            if (dropped) expandedKeys = kept
            if (departures.length) statusText = ""
            else if (loading) statusText = i18n("Loading …")
            else statusText = filterActive ? i18n("No matching departures in the next hours. Check your filter.")
                                           : i18n("No departures in the next hours.")
        } catch (e) {
            console.warn("Bahn Abfahrten: processing error: " + e)
            statusText = i18n("Processing failed: %1", e)
        }
    }

    // Filter or number of departures changed: rebuild from the data we have; if the list is now too short,
    // reload (this may fetch later windows)
    function listSettingsChanged() {
        rebuild()
        if (departures.length < Plasmoid.configuration.maxResults) invalidate()
    }

    // Mark the data as stale; reload only if the popup is open
    function invalidate() {
        lastRefresh = 0
        if (expanded) refresh(true)
    }

    // If the API does not answer, abort the fetch so that the automatic refresh keeps running
    Timer {
        id: watchdog
        interval: 30000
        onTriggered: {
            if (!root.loading) return
            root.cancelPending()
            root.statusText = i18n("No response from the DB API after 30 s. Please check your connection.")
        }
    }

    // Refresh only while the popup is open (and never more often than the configured interval)
    Timer {
        interval: root.refreshMs
        running: root.expanded
        repeat: true
        onTriggered: root.refresh(false)
    }
    onExpandedChanged: function () {
        if (!root.expanded) return
        root.rebuild()      // hide trains that have already left right away
        root.refresh(false)
    }

    // Between two fetches re-evaluate the list every minute (no network)
    Timer {
        interval: 60000
        running: root.expanded
        repeat: true
        onTriggered: root.rebuild()
    }

    Connections {
        target: Plasmoid.configuration
        function onStopEvaChanged() {
            root.cancelPending()
            root.rawData = null
            root.resetFar()
            root.horizon = null
            root.departures = []
            root.statusText = i18n("Loading …")
            root.invalidate()
        }
        function onClientIdChanged() { root.invalidate() }
        function onApiKeyChanged() { root.adoptConfigKey() }   // empty values are ignored
        function onMaxResultsChanged() { root.listSettingsChanged() }
        function onFilterLinesChanged() { root.listSettingsChanged() }
        function onFilterStopsChanged() { root.listSettingsChanged() }
    }

    // ---------- Display ----------

    function delayColor(d) {
        if (d.cancelled || d.delay >= 5) return Kirigami.Theme.negativeTextColor
        if (d.delay >= 1) return Kirigami.Theme.neutralTextColor
        if (d.scheduleOnly) return Kirigami.Theme.textColor        // timetable only: neither good nor bad news
        return Kirigami.Theme.positiveTextColor
    }
    function delayLabel(d) {
        if (d.cancelled) return tr.cancelled
        if (d.delay >= 1) return Qt.formatTime(d.actual, "hh:mm") + " (+" + d.delay + ")"
        return d.scheduleOnly ? tr.scheduled : tr.onTime
    }

    // Fewer departures than configured: hint how far the preview reaches
    readonly property string countHint: {
        const n = departures.length
        const max = Plasmoid.configuration.maxResults
        if (n === 0 || n >= max || !horizon) return ""
        return i18n("%1 of %2 departures (preview until %3)", n, max, Qt.formatTime(horizon, "hh:mm")) + " · "
    }

    // Spoken text of a departure for screen readers (one sentence instead of five columns)
    function accessibleRow(d) {
        const parts = [tr.departureAt(Qt.formatTime(d.planned, "hh:mm"))]
        if (d.cancelled) parts.push(tr.cancelled)
        else if (d.delay >= 1) parts.push(tr.expectedAt(Qt.formatTime(d.actual, "hh:mm")) + ", " + tr.minutesLate(d.delay))
        else parts.push(d.scheduleOnly ? tr.scheduled : tr.onTime)
        parts.push(tr.lineName(d.line))
        parts.push(tr.toDestination(d.direction))
        if (d.platform !== "") parts.push(tr.platformSpoken(d.platform))
        return parts.join(", ")
    }

    function toggleDetails(key) {
        const next = Object.assign({}, expandedKeys)
        if (next[key]) delete next[key]
        else next[key] = true
        expandedKeys = next
    }

    // Plain text that can be reached with Tab, so screen reader users can read it while tabbing through
    component InfoLabel: PlasmaComponents.Label {
        activeFocusOnTab: true
        wrapMode: Text.WordWrap
        Accessible.role: Accessible.StaticText
        Accessible.name: text
        Accessible.focusable: true
        Rectangle {     // visible keyboard focus
            anchors.fill: parent
            anchors.margins: -2
            visible: parent.activeFocus
            color: "transparent"
            border.width: 1
            border.color: Kirigami.Theme.focusColor
            radius: 2
        }
    }

    // Label with a fixed column width so that all rows line up
    component FixedLabel: PlasmaComponents.Label {
        property real colWidth: Kirigami.Units.gridUnit * 3
        Layout.minimumWidth: colWidth
        Layout.preferredWidth: colWidth
        Layout.maximumWidth: colWidth
        Accessible.ignored: true
    }

    compactRepresentation: MouseArea {
        id: compact
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: i18n("%1: show departures", root.stopName || i18n("Bahn Abfahrten"))
        Accessible.onPressAction: root.expanded = !root.expanded
        Keys.onReturnPressed: root.expanded = !root.expanded
        Keys.onEnterPressed: root.expanded = !root.expanded
        Keys.onSpacePressed: root.expanded = !root.expanded
        onClicked: root.expanded = !root.expanded

        Kirigami.Icon {
            anchors.fill: parent
            source: Qt.resolvedUrl("train.svg")
            // monochrome symbol drawn in the text colour of the Plasma theme (light/dark)
            isMask: true
            color: Kirigami.Theme.textColor
            Accessible.ignored: true
        }
        Rectangle {     // visible keyboard focus
            anchors.fill: parent
            visible: compact.activeFocus
            color: "transparent"
            border.width: 2
            border.color: Kirigami.Theme.focusColor
            radius: Kirigami.Units.smallSpacing
        }
    }

    fullRepresentation: ColumnLayout {
        id: board
        Layout.minimumWidth: Kirigami.Units.gridUnit * 30
        Layout.preferredWidth: Kirigami.Units.gridUnit * 38
        Layout.minimumHeight: Kirigami.Units.gridUnit * 14
        spacing: Kirigami.Units.smallSpacing

        // Width of the line column: as wide as the longest line name in the list ("RE 9/RB 59"),
        // but at least 3 grid units and at most 9, so the destination keeps enough room
        readonly property real lineColWidth: {
            let w = Kirigami.Units.gridUnit * 3
            for (const d of root.departures) w = Math.max(w, Math.ceil(lineMetrics.advanceWidth(d.line)))
            return Math.min(w, Kirigami.Units.gridUnit * 9)
        }
        // Width of the actual-time column: the widest text ("21:28 (+12)", "pünktlich", ...) plus the same
        // free space that follows the planned time, so both gaps look alike and the destination gets the rest
        readonly property real delayColWidth: {
            const slack = Kirigami.Units.gridUnit * 3 - lineMetrics.advanceWidth("00:00")
            let w = 0
            for (const d of root.departures) w = Math.max(w, Math.ceil(lineMetrics.advanceWidth(root.delayLabel(d))))
            return Math.min(w + Math.max(slack, 0), Kirigami.Units.gridUnit * 9)
        }
        PlasmaComponents.Label {      // only provides the (bold) font for the measurement
            id: lineProbe
            visible: false
            font.bold: true
        }
        FontMetrics {
            id: lineMetrics
            font: lineProbe.font
        }

        RowLayout {
            Layout.fillWidth: true
            Kirigami.Heading {
                level: 3
                text: root.stopName || i18n("Bahn Abfahrten")
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            PlasmaComponents.ToolButton {
                icon.name: "view-refresh"
                onClicked: root.refresh(true)
                Accessible.name: i18n("Refresh")
                Accessible.description: i18n("Reloads the departures")
                PlasmaComponents.ToolTip { text: i18n("Refresh") }
            }
            PlasmaComponents.ToolButton {
                icon.name: "configure"
                onClicked: {
                    const a = Plasmoid.internalAction("configure")
                    if (a) a.trigger()
                }
                Accessible.name: i18n("Settings")
                Accessible.description: i18n("Opens the settings of this widget")
                PlasmaComponents.ToolTip { text: i18n("Settings") }
            }
            PlasmaComponents.ToolButton {
                id: pinButton
                checkable: true
                checked: Plasmoid.configuration.pin
                onToggled: Plasmoid.configuration.pin = checked
                icon.name: "window-pin"
                display: PlasmaComponents.ToolButton.IconOnly
                text: i18n("Keep open")
                Accessible.name: text
                Accessible.description: i18n("Keeps the window open when you work in another application")
                PlasmaComponents.ToolTip.text: text
                PlasmaComponents.ToolTip.delay: Kirigami.Units.toolTipDelay
                PlasmaComponents.ToolTip.visible: hovered
            }
        }

        InfoLabel {
            visible: root.statusText !== ""
            text: root.statusText
            Layout.fillWidth: true
        }

        ListView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: root.departures
            // Create all rows (at most 30) even when they are scrolled out of view, so that Tab
            // and the arrow keys can reach every one of them
            cacheBuffer: Kirigami.Units.gridUnit * 150
            Accessible.role: Accessible.List
            Accessible.name: i18n("Departures %1", root.stopName)

            delegate: Item {
                id: rowItem

                required property int index
                required property var modelData
                readonly property var d: modelData
                readonly property bool hasNotes: d.notes.length > 0
                readonly property string key: d.planned.getTime() + "|" + d.line + "|" + d.direction
                readonly property bool open: hasNotes && root.expandedKeys[key] === true

                width: ListView.view.width
                height: content.implicitHeight + Kirigami.Units.smallSpacing * 2

                // Accessibility: one row = one sentence; with notes it behaves like a toggle (expanded/collapsed)
                Accessible.role: hasNotes ? Accessible.Button : Accessible.ListItem
                Accessible.name: root.accessibleRow(d)
                Accessible.description: d.notes.join(". ")
                Accessible.checkable: hasNotes
                Accessible.checked: open
                Accessible.onPressAction: if (hasNotes) root.toggleDetails(key)

                // Keyboard: Tab (and Up/Down) reaches every row, so a screen reader user can go through
                // the whole list the same way whether or not there are disruptions.
                // Enter/Space expands and collapses rows that have notes.
                activeFocusOnTab: true
                Accessible.focusable: true
                Keys.onReturnPressed: if (hasNotes) root.toggleDetails(key)
                Keys.onEnterPressed: if (hasNotes) root.toggleDetails(key)
                Keys.onSpacePressed: if (hasNotes) root.toggleDetails(key)
                Keys.onUpPressed: {
                    const prev = ListView.view.itemAtIndex(index - 1)
                    if (prev) prev.forceActiveFocus()
                }
                Keys.onDownPressed: {
                    const next = ListView.view.itemAtIndex(index + 1)
                    if (next) next.forceActiveFocus()
                }
                onActiveFocusChanged: if (activeFocus) ListView.view.positionViewAtIndex(index, ListView.Contain)

                // Zebra stripes: every second row slightly highlighted (follows light/dark themes)
                Rectangle {
                    anchors.fill: parent
                    radius: Kirigami.Units.smallSpacing
                    color: rowItem.index % 2 === 1
                           ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.08)
                           : "transparent"
                }

                // Visible keyboard focus
                Rectangle {
                    anchors.fill: parent
                    visible: rowItem.activeFocus
                    color: "transparent"
                    border.width: 2
                    border.color: Kirigami.Theme.focusColor
                    radius: Kirigami.Units.smallSpacing
                }

                // Rows with notes can be expanded and collapsed by click
                MouseArea {
                    anchors.fill: parent
                    enabled: rowItem.hasNotes
                    cursorShape: rowItem.hasNotes ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        rowItem.forceActiveFocus()
                        root.toggleDetails(rowItem.key)
                    }
                }

                ColumnLayout {
                    id: content
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: Kirigami.Units.smallSpacing
                    anchors.rightMargin: Kirigami.Units.smallSpacing
                    spacing: 0

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Kirigami.Units.largeSpacing

                        // Planned departure
                        FixedLabel {
                            text: Qt.formatTime(rowItem.d.planned, "hh:mm")
                            font.bold: true
                            font.strikeout: rowItem.d.cancelled
                        }
                        // Actual time + delay
                        FixedLabel {
                            colWidth: board.delayColWidth
                            text: root.delayLabel(rowItem.d)
                            color: root.delayColor(rowItem.d)
                            // "scheduled" (no real-time data) is slightly dimmed
                            opacity: (rowItem.d.scheduleOnly && !rowItem.d.cancelled && rowItem.d.delay < 1) ? 0.7 : 1
                            font.bold: true
                            elide: Text.ElideRight
                        }
                        // Line
                        FixedLabel {
                            colWidth: board.lineColWidth
                            text: rowItem.d.line
                            font.bold: true
                            elide: Text.ElideRight
                        }
                        // Destination (takes the remaining width); a changed destination is coloured
                        PlasmaComponents.Label {
                            text: rowItem.d.direction
                            color: rowItem.d.directionChanged ? Kirigami.Theme.neutralTextColor : Kirigami.Theme.textColor
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            Layout.preferredWidth: 0
                            Accessible.ignored: true
                        }
                        // Platform; a changed platform is coloured
                        FixedLabel {
                            colWidth: Kirigami.Units.gridUnit * 3.5
                            text: rowItem.d.platform !== "" ? tr.platformShort(rowItem.d.platform) : ""
                            color: rowItem.d.platformChanged ? Kirigami.Theme.neutralTextColor : Kirigami.Theme.textColor
                            horizontalAlignment: Text.AlignRight
                            opacity: rowItem.d.platformChanged ? 1 : 0.8
                        }
                        // Arrow: the row has notes and can be expanded
                        Item {
                            Layout.minimumWidth: Kirigami.Units.iconSizes.small
                            Layout.preferredWidth: Kirigami.Units.iconSizes.small
                            Layout.maximumWidth: Kirigami.Units.iconSizes.small
                            Layout.preferredHeight: Kirigami.Units.iconSizes.small
                            Kirigami.Icon {
                                anchors.fill: parent
                                visible: rowItem.hasNotes
                                source: rowItem.open ? "go-up" : "go-down"
                                Accessible.ignored: true
                            }
                        }
                    }

                    // Expanded: delay reason, changed destination/platform, replacement service
                    PlasmaComponents.Label {
                        visible: rowItem.open
                        text: rowItem.d.notes.join("\n")
                        wrapMode: Text.WordWrap
                        opacity: 0.8
                        Layout.fillWidth: true
                        Layout.leftMargin: Kirigami.Units.gridUnit * 3 + Kirigami.Units.largeSpacing
                        Layout.topMargin: Kirigami.Units.smallSpacing
                        Accessible.ignored: true     // already part of the row's description
                    }
                }
            }
        }

        InfoLabel {
            text: (root.updatedAt ? i18n("Updated: %1", root.updatedAt) + " · " : "")
                  + root.countHint
                  + (root.filterActive ? i18n("Filter active") + " · " : "")
                  + i18n("Data: Deutsche Bahn")
            // the separator would be read aloud as a symbol; a full stop gives a natural pause
            Accessible.name: text.replace(/ · /g, ". ")
            font.pointSize: Kirigami.Theme.smallFont.pointSize
            opacity: 0.8
            Layout.fillWidth: true
        }
    }
}
