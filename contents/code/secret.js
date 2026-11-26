// SPDX-License-Identifier: GPL-3.0-or-later

// Storing the API key in the system keyring (Secret Service, e.g. KWallet or KeePassXC)
// through the program "secret-tool". Pure helper functions; the commands are executed
// by SecretStore.qml.

var SERVICE = "io.github.codebyado.bahnabfahrten"
var ACCOUNT = "apikey"
var LABEL = "Bahn Abfahrten API key"

// Text as a single shell argument in single quotes
function shQuote(s) {
    return "'" + String(s).replace(/'/g, "'\\''") + "'"
}

// The nonce makes every command unique, because the engine does not start identical commands again
function lookupCommand(nonce) {
    return "secret-tool lookup service " + SERVICE + " account " + ACCOUNT + " # " + nonce
}

// The key reaches secret-tool on stdin (not as an argument of secret-tool). Note: the key is
// part of the "sh -c" command line, so it is briefly visible in the process list while the command runs.
function storeCommand(value, nonce) {
    return "printf '%s' " + shQuote(value)
         + " | secret-tool store --label=" + shQuote(LABEL)
         + " service " + SERVICE + " account " + ACCOUNT + " # " + nonce
}

// Exit status -> "ok" | "notfound" | "unavailable" | "timeout" | "error"
function status(code, err) {
    if (code === -1) return "timeout"
    if (code === 0) return "ok"
    if (code === 127 || /secret-tool: (command )?not found/i.test(err || "")) return "unavailable"
    if (code === 1 && !(err || "").trim()) return "notfound"    // lookup without a match: exit 1, no message
    return "error"
}

// Result of "secret-tool lookup" -> { status, value }
function lookupResult(code, out, err) {
    const value = String(out || "").trim()
    let st = status(code, err)
    if (st === "ok" && value === "") st = "notfound"
    return { status: st, value: st === "ok" ? value : "" }
}
