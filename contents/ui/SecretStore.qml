// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import org.kde.plasma.plasma5support as P5Support

import "../code/secret.js" as Secret

// Reads and writes the API key in the system keyring (through "secret-tool").
// All calls are asynchronous. Status: "ok" | "notfound" | "unavailable" | "timeout" | "error".
QtObject {
    id: store

    property int nonce: 0
    property var pending: ({})      // command -> handler(code, stdout, stderr)

    // cb(status, value)
    function lookup(cb) {
        run(Secret.lookupCommand(++nonce), function (code, out, err) {
            const r = Secret.lookupResult(code, out, err)
            cb(r.status, r.value)
        })
    }

    // Stores the key and reads it back to verify. cb(status)
    function save(value, cb) {
        run(Secret.storeCommand(value, ++nonce), function (code, out, err) {
            const st = Secret.status(code, err)
            if (st !== "ok") { cb(st); return }
            lookup(function (st2, v) { cb(st2 === "ok" && v === value ? "ok" : "error") })
        })
    }

    function run(cmd, handler) {
        pending[cmd] = handler
        guard.restart()
        exec.connectSource(cmd)
    }

    function finish(cmd, code, out, err) {
        const h = pending[cmd]
        if (!h) return
        delete pending[cmd]
        if (Object.keys(pending).length === 0) guard.stop()
        h(code, out, err)
    }

    property var exec: P5Support.DataSource {
        engine: "executable"
        connectedSources: []
        onNewData: function (source, data) {
            disconnectSource(source)
            store.finish(source, data["exit code"], String(data["stdout"] || ""), String(data["stderr"] || ""))
        }
    }

    // If the keyring does not answer (e.g. locked, prompt left unanswered), give up on the pending calls
    property var guard: Timer {
        interval: 60000
        onTriggered: {
            for (const cmd of Object.keys(store.pending)) {
                store.exec.disconnectSource(cmd)
                store.finish(cmd, -1, "", "")
            }
        }
    }
}
