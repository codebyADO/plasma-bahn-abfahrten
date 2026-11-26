#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Build the installable .plasmoid file (a ZIP with metadata.json at its top level).

Usage:  python3 package.py            ->  dist/<Id>-<Version>.plasmoid
Test:   kpackagetool6 --type Plasma/Applet --install dist/<Id>-<Version>.plasmoid
Upload that file to the KDE Store (category "Plasma 6 Applets") and attach it to the GitHub release.
"""
import json
import os
import zipfile

ROOT = os.path.dirname(os.path.abspath(__file__))
# translate/ (po files, scripts) and docs/ (screenshots) are development-only: only the compiled .mo under contents/locale/ ships
SKIP_DIRS = {".git", "dist", "__pycache__", "translate", "docs"}
SKIP_FILES = {"AGENTS.md", "package.py", ".gitignore"}

with open(os.path.join(ROOT, "metadata.json"), encoding="utf-8") as f:
    plugin = json.load(f)["KPlugin"]
out_dir = os.path.join(ROOT, "dist")
os.makedirs(out_dir, exist_ok=True)
target = os.path.join(out_dir, "%s-%s.plasmoid" % (plugin["Id"], plugin["Version"]))

with zipfile.ZipFile(target, "w", zipfile.ZIP_DEFLATED) as z:
    for base, dirs, files in os.walk(ROOT):
        dirs[:] = sorted(d for d in dirs if d not in SKIP_DIRS)
        for name in sorted(files):
            if name in SKIP_FILES or name.endswith((".plasmoid", ".tar.gz", "~")):
                continue
            path = os.path.join(base, name)
            z.write(path, os.path.relpath(path, ROOT))
print(target)
