#!/usr/bin/env bash
# Installs Godot $GODOT_VERSION and its single-threaded web export templates (Linux, used by CI).
# Downloads are kept in ~/godot-cache, which the workflow caches between runs.
set -euo pipefail
cache=~/godot-cache/$GODOT_VERSION
templates=~/.local/share/godot/export_templates/${GODOT_VERSION/-/.}
url=https://github.com/godotengine/godot/releases/download/$GODOT_VERSION

if [ ! -f "$cache/templates/web_nothreads_release.zip" ]; then
  mkdir -p "$cache/templates"
  curl -fsSL -o /tmp/godot.zip "$url/Godot_v${GODOT_VERSION}_linux.x86_64.zip"
  unzip -qo /tmp/godot.zip -d "$cache"
  mv "$cache/Godot_v${GODOT_VERSION}_linux.x86_64" "$cache/godot"
  curl -fsSL -o /tmp/templates.tpz "$url/Godot_v${GODOT_VERSION}_export_templates.tpz"
  unzip -qjo /tmp/templates.tpz 'templates/web_nothreads_*' templates/version.txt -d "$cache/templates"
  rm /tmp/godot.zip /tmp/templates.tpz
fi
mkdir -p "$templates"
cp "$cache"/templates/* "$templates/"
sudo ln -sf "$cache/godot" /usr/local/bin/godot
godot --version
