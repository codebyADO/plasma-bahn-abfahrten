#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# Collect the texts from the source code into translate/template.pot and merge them into all *.po files.
# Requires: gettext (xgettext, msgmerge)
set -e
cd "$(dirname "$0")"
DOMAIN="plasma_applet_io.github.codebyado.bahnabfahrten"

find ../contents -name '*.qml' -o -name '*.js' | sort > infiles.list

xgettext \
    --from-code=UTF-8 \
    --language=JavaScript \
    --package-name="$DOMAIN" \
    --copyright-holder="" \
    --msgid-bugs-address="" \
    --add-comments=i18n \
    --keyword=i18n:1 \
    --keyword=i18nc:1c,2 \
    --keyword=i18np:1,2 \
    --keyword=i18ncp:1c,2,3 \
    --files-from=infiles.list \
    --output=template.pot
rm -f infiles.list

# xgettext writes "public domain" into the header when no copyright holder is given
sed -i 's/^# This file is put in the public domain\./# This file is distributed under the same license as the package (GPL-3.0-or-later)./' template.pot

for po in *.po; do
    [ -e "$po" ] || continue
    msgmerge --quiet --update --backup=none "$po" template.pot
    echo "updated: $po"
done
