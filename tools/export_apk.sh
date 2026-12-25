#!/bin/bash
# Esporta l'APK firmato. Uso: tools/export_apk.sh percorso/chiave.keystore
# Servono Godot 4.8 con i modelli di esportazione e Android SDK configurato nelle impostazioni dell'editor.
set -e
cd "$(dirname "$0")/.."
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$1"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="${KEY_USER:-androiddebugkey}"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="${KEY_PASS:-android}"
python3 tools/alleggerisci.py
godot --headless --path . --import > /dev/null
python3 tools/trasparenze.py
mkdir -p build
godot --headless --path . --export-release Android build/TiroCometa.apk
