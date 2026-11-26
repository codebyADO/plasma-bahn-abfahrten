#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# Compile all *.po files to .mo files and put them into the package:
# contents/locale/<language>/LC_MESSAGES/plasma_applet_io.github.codebyado.bahnabfahrten.mo
# Requires: gettext (msgfmt)
set -e
cd "$(dirname "$0")"
DOMAIN="plasma_applet_io.github.codebyado.bahnabfahrten"

for po in *.po; do
    [ -e "$po" ] || continue
    lang="${po%.po}"
    dir="../contents/locale/$lang/LC_MESSAGES"
    mkdir -p "$dir"
    msgfmt --check --output-file="$dir/$DOMAIN.mo" "$po"
    echo "built: $dir/$DOMAIN.mo"
done
