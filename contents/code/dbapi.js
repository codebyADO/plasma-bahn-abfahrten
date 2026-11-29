// SPDX-License-Identifier: GPL-3.0-or-later

// Shared logic for the widget and the settings page.
// Departures: DB OpenBoards API (JSON, POST).
// Station search: DB StaDa (station-data, JSON, GET).

var OB_BASE = "https://apis.deutschebahn.com/db-api-marketplace/apis/open-boards/v1"
var SD_BASE = "https://apis.deutschebahn.com/db-api-marketplace/apis/station-data/v2"
var WINDOW_MINUTES = 30      // length of an OpenBoards time window (API default)
var WINDOW_COUNT = 4         // 4 × 30 min = 2 hours of preview, fetched on every refresh
var MAX_WINDOWS = 24         // 24 × 30 min = 12 hours: upper limit when a filter leaves too few departures
var FAR_BATCH = 5            // later windows are fetched in batches of this size (API limit: 10 requests per second)
var FAR_TTL_MS = 20 * 60000  // later windows (no real-time data there) are reused for this long
var LOOKBEHIND_MINUTES = 5   // the first window starts a little in the past

function pad(n) {
    return (n < 10 ? "0" : "") + n
}

// Local time as ISO 8601 with offset, e.g. "2026-11-20T19:00:00+01:00"
function isoLocal(d) {
    const off = -d.getTimezoneOffset()
    const a = Math.abs(off)
    return d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate())
         + "T" + pad(d.getHours()) + ":" + pad(d.getMinutes()) + ":" + pad(d.getSeconds())
         + (off >= 0 ? "+" : "-") + pad(Math.floor(a / 60)) + ":" + pad(a % 60)
}

// Start of the first window for a base time (a little in the past, whole minutes)
function firstWindowStart(baseMs) {
    const start = new Date(baseMs - LOOKBEHIND_MINUTES * 60000)
    start.setSeconds(0, 0)
    return start
}

// Start time of window number i (0-based), e.g. "2026-11-20T19:25:00+01:00"
function windowStart(baseMs, i) {
    return isoLocal(new Date(firstWindowStart(baseMs).getTime() + i * WINDOW_MINUTES * 60000))
}

// Start times of the windows fetched on every refresh
function timeWindows(nowMs) {
    const out = []
    for (let i = 0; i < WINDOW_COUNT; i++) out.push(windowStart(nowMs, i))
    return out
}

// End of the first `count` windows (this is how far the preview reaches)
function windowsEnd(baseMs, count) {
    return new Date(firstWindowStart(baseMs).getTime() + count * WINDOW_MINUTES * 60000)
}

function parseIso(s) {
    if (!s) return null
    const d = new Date(s)
    return isNaN(d.getTime()) ? null : d
}

// Entry in the preferred language (langs, e.g. ["deu", "eng"]); otherwise the first one available
function pickLang(list, langs) {
    if (!list || list.length === 0) return null
    for (const l of (langs || [])) {
        const hit = list.find(x => x.language === l)
        if (hit) return hit
    }
    return list[0]
}

// Text in the preferred language (field text for messages, name for stops)
function localName(list, langs) {
    const hit = pickLang(list, langs)
    return hit ? (hit.text || hit.name || "") : ""
}

// Stop names by EVA number
function nameMap(resp, langs) {
    const m = {}
    for (const s of (resp.stopPlaces || [])) {
        const n = localName(s.localizedNames, langs)
        if (s.evaNumber && n) m[s.evaNumber] = n
    }
    return m
}

// Message ID -> readable text (reasons, quality deviations, notices).
// Attributes such as bicycle carriage are not relevant for delays and are left out.
// T: translated texts (Tr.qml), langs: preferred languages of the DB texts
function messageTable(resp, T, langs) {
    const out = {}
    const m = resp.messages || {}
    for (const x of (m.risCauseCodes || [])) {
        const t = localName(x.descriptions, langs)
        if (t) out[x.messageID] = T.reason(t)
    }
    for (const x of (m.risQualityDeviations || [])) {
        const t = localName(x.descriptions, langs)
        if (t) out[x.messageID] = T.notice(t)
    }
    for (const x of (m.notes || [])) {
        const desc = pickLang(x.descriptions, langs)
        const t = desc ? (desc.textShort || desc.text) : ""
        if (t) out[x.messageID] = T.notice(t)
    }
    return out
}

// IDs of the delay reasons (risCauseCodes) among the messages. They are only shown for trains that are
// really late or cancelled: the DB keeps a reason such as "delay from the previous trip" on a train that
// has made up the time, which would be confusing next to "on time".
function reasonIds(resp) {
    const ids = {}
    for (const x of ((resp.messages || {}).risCauseCodes || [])) ids[x.messageID] = true
    return ids
}

// Line name: "S1" stays "S1", "RB33" becomes "RB 33"; without a line: category + number ("ICE 560")
function lineName(cat, num, ln) {
    if (ln) {
        const m = /^([A-Za-z]+)\s*(\d.*)$/.exec(ln)
        if (m) return m[1] === "S" ? m[1] + m[2] : m[1] + " " + m[2]
        return ln
    }
    return ((cat || "") + " " + (num || "")).trim()
}

// One departure from an OpenBoards entry
function makeItem(d, names, msgs, reasons, T) {
    const info = d.journeyInfo || {}
    const transport = d.transport || info.transportAtStart || {}
    const planned = parseIso(d.timeSchedule || info.scheduledStartTime)
    if (!planned) return null
    const actual = parseIso(d.time) || planned
    const cancelled = d.cancelled === true
    // "SCHEDULE": the API delivers no real-time data (timetable time only), so "on time" would be wrong.
    // "PREVIEW" (and anything else) carries a real-time forecast.
    const scheduleOnly = d.timeType === "SCHEDULE"
    const delay = Math.round((actual.getTime() - planned.getTime()) / 60000)
    const showReasons = cancelled || delay >= 1

    const plannedDest = info.destination ? info.destination.evaNumber : ""
    const dirStop = transport.direction && transport.direction.stopPlaces ? transport.direction.stopPlaces[0] : null
    // Actual destination: differing destination, otherwise direction of travel, otherwise planned destination
    const actualDest = (info.differingDestination && info.differingDestination.evaNumber)
                    || (dirStop && dirStop.evaNumber) || plannedDest
    const direction = names[actualDest] || actualDest || ""
    const plannedDirection = names[plannedDest] || plannedDest || ""
    const directionChanged = !!actualDest && !!plannedDest && actualDest !== plannedDest

    const platform = d.platform ? (d.platform.name || "") : ""
    const plannedPlatform = d.platformSchedule ? (d.platformSchedule.name || "") : ""
    const platformChanged = plannedPlatform !== "" && platform !== "" && platform !== plannedPlatform

    const via = transport.via || []
    const path = via.filter(v => !v.cancelled).map(v => names[v.evaNumber] || v.evaNumber)
    path.push(direction)

    const notes = []
    for (const id of (d.messages || [])) {
        if (reasons[id] && !showReasons) continue
        const t = msgs[id]
        if (t && notes.indexOf(t) < 0) notes.push(t)
    }
    if (d.replacementTransport) notes.push(T.replacementService)
    if (directionChanged && !cancelled) notes.push(T.destinationChanged(direction, plannedDirection))
    if (platformChanged && !cancelled) notes.push(T.platformChanged(platform, plannedPlatform))
    for (const v of via) {
        if (v.cancelled) notes.push(T.stopCancelled(names[v.evaNumber] || v.evaNumber))
    }
    if (d.futureDisruptions) notes.push(T.furtherDisruption)

    return {
        planned: planned,
        actual: actual,
        cancelled: cancelled,
        delay: delay,
        scheduleOnly: scheduleOnly,
        line: lineName(transport.category, transport.journeyNumber, transport.line ? transport.line.name : ""),
        direction: direction,
        directionChanged: directionChanged,
        platform: platform,
        platformChanged: platformChanged,
        path: path,
        notes: notes
    }
}

// Coupled train parts (same time + same platform, different destinations) -> one row "A / B"
function mergeParts(parts, T) {
    if (parts.length === 1) return parts[0]
    parts.sort((a, b) => a.direction < b.direction ? -1 : (a.direction > b.direction ? 1 : 0))
    const live = parts.filter(p => !p.cancelled)
    const best = (live.length ? live : parts).reduce((a, b) => b.actual > a.actual ? b : a)
    const lines = []
    const dirs = []
    const notes = []
    let path = []
    for (const p of parts) {
        if (!lines.includes(p.line)) lines.push(p.line)
        const dl = (p.cancelled && live.length) ? T.cancelledDestination(p.direction) : p.direction
        if (!dirs.includes(dl)) dirs.push(dl)
        for (const n of p.notes) {
            if (!notes.includes(n)) notes.push(n)
        }
        path = path.concat(p.path)
    }
    return {
        planned: parts[0].planned,
        actual: best.actual,
        cancelled: live.length === 0,
        delay: best.delay,
        scheduleOnly: parts.every(p => p.scheduleOnly),
        line: lines.join("/"),
        direction: dirs.join(" / "),
        directionChanged: parts.some(p => p.directionChanged),
        platform: parts[0].platform,
        platformChanged: parts.some(p => p.platformChanged),
        path: path,
        notes: notes
    }
}

function normLine(s) {
    return s.replace(/\s+/g, "").toLowerCase()
}

// "S1, RB 33" -> ["S1", "RB 33"]
function parseList(text) {
    return (text || "").split(",").map(s => s.trim()).filter(s => s !== "")
}

// Filter: a train stays if one of its parts matches the line AND runs via one of the stops
function matchesFilter(parts, lines, stops) {
    return parts.some(p =>
        (lines.length === 0 || lines.includes(normLine(p.line)))
        && (stops.length === 0 || p.path.some(st => stops.some(f => st.toLowerCase().includes(f)))))
}

// OpenBoards responses (one per time window) -> sorted departure list
// opts: { nowMs, maxResults, lines: [..], stops: [..], tr: texts (Tr.qml), langs: ["deu", "eng"] }
function buildDepartures(responses, opts) {
    const T = opts.tr
    const langs = opts.langs || []
    const seen = {}
    const items = []
    for (const resp of responses) {
        if (!resp) continue
        const names = nameMap(resp, langs)
        const msgs = messageTable(resp, T, langs)
        const reasons = reasonIds(resp)
        for (const d of (resp.departures || [])) {
            const key = d.journeyId || d.departureId
            if (seen[key]) continue          // the same trip in two windows only once
            seen[key] = true
            const it = makeItem(d, names, msgs, reasons, T)
            if (it && it.actual.getTime() >= opts.nowMs - 60000) items.push(it)
        }
    }

    // Same time + same platform -> one train (split/coupled train)
    const byPlatform = {}
    const groups = []
    for (const it of items) {
        const gk = it.platform ? it.planned.getTime() + "|" + it.platform : ""
        if (gk && byPlatform[gk]) { byPlatform[gk].push(it); continue }
        const group = [it]
        if (gk) byPlatform[gk] = group
        groups.push(group)
    }

    const lines = (opts.lines || []).map(normLine)
    const stops = (opts.stops || []).map(s => s.toLowerCase())

    return groups.filter(g => matchesFilter(g, lines, stops))
                 .map(g => mergeParts(g, T))
                 .sort((a, b) => a.actual - b.actual)
                 .slice(0, opts.maxResults)
}

// One HTTP request. ok(text) on HTTP 200, otherwise fail(statusCode | error text).
// Returns the XHR object so that the caller can cancel it with abort().
function send(method, url, headers, body, ok, fail) {
    const xhr = new XMLHttpRequest()
    xhr.open(method, url)
    for (const k in headers) xhr.setRequestHeader(k, headers[k])
    xhr.onreadystatechange = function () {
        if (xhr.readyState !== XMLHttpRequest.DONE) return
        if (xhr.status !== 200) { fail(xhr.status); return }
        try {
            ok(xhr.responseText)
        } catch (e) {
            console.warn("Bahn Abfahrten: parse error: " + e)
            fail("Parse error: " + e)
        }
    }
    xhr.send(body === undefined ? null : body)
    return xhr
}

function authHeaders(clientId, apiKey) {
    return {
        "DB-Client-Id": clientId.trim(),
        "DB-Api-Key": apiKey.trim(),
        "Accept": "application/json"
    }
}

// Departures of one time window (OpenBoards)
function fetchWindow(eva, timeStart, clientId, apiKey, ok, fail) {
    const body = {
        stopPlaceOrStation: { evaNumbers: [eva] },
        timeWindow: { timeStart: timeStart },
        maxViaStops: 10,
        maxEntriesPerTransportType: 30
        // "languages" is omitted on purpose: the API then returns German and English; localName() picks one
    }
    const headers = authHeaders(clientId, apiKey)
    headers["Content-Type"] = "application/json"
    return send("POST", OB_BASE + "/departures", headers, JSON.stringify(body),
                function (text) { ok(JSON.parse(text)) },
                fail)
}

// Station search (StaDa). The wildcard "*" is appended automatically, e.g. "München Hbf" -> "München Hbf*".
// ok([{ name, eva }]) on success; the main EVA number of each station is used.
function searchStations(query, clientId, apiKey, ok, fail) {
    const url = SD_BASE + "/stations?searchstring=" + encodeURIComponent(query.trim() + "*") + "&limit=10"
    return send("GET", url, authHeaders(clientId, apiKey), undefined,
                function (text) { ok(parseStationList(JSON.parse(text))) },
                fail)
}

// StaDa response -> [{ name, eva }]
function parseStationList(data) {
    const out = []
    for (const s of (data.result || [])) {
        const evs = s.evaNumbers || []
        const main = evs.find(e => e.isMain) || evs[0]
        if (s.name && main) out.push({ name: s.name, eva: String(main.number) })
    }
    return out
}
