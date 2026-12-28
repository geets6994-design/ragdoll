#!/usr/bin/env bash
# Fabrique Ragdoll.apk et le dossier de l'AppImage. Usage : outils/construire.sh <numero de version>
set -euo pipefail
cd "$(dirname "$0")/.."
N="${1:-1}"
: "${GODOT:=godot}" "${ANDROID_HOME:?}" "${JAVA_HOME:?}" "${CLE:?}" "${CLE_MDP:?}"
mkdir -p build/Ragdoll.AppDir "$HOME/.config/godot"
cat > "$HOME/.config/godot/editor_settings-4.5.tres" <<EOF
[gd_resource type="EditorSettings" format=3]
[resource]
export/android/java_sdk_path = "$JAVA_HOME"
export/android/android_sdk_path = "$ANDROID_HOME"
EOF
sed -i "s/^version\/code=.*/version\/code=$N/; s/^version\/name=.*/version\/name=\"0.$N\"/" game/export_presets.cfg
"$GODOT" --headless --path game --import
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$CLE" GODOT_ANDROID_KEYSTORE_RELEASE_USER=ragdoll GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$CLE_MDP"
"$GODOT" --headless --path game --export-release Android "$PWD/build/Ragdoll.apk"
test -s build/Ragdoll.apk
"$GODOT" --headless --path game --export-release Linux "$PWD/build/Ragdoll.AppDir/ragdoll.x86_64"
test -s build/Ragdoll.AppDir/ragdoll.pck
cp game/icon.png build/Ragdoll.AppDir/ragdoll.png
printf '#!/bin/sh\nexec "$(dirname "$(readlink -f "$0")")/ragdoll.x86_64" "$@"\n' > build/Ragdoll.AppDir/AppRun
printf '[Desktop Entry]\nType=Application\nName=Ragdoll\nExec=ragdoll.x86_64\nIcon=ragdoll\nCategories=Game;\n' > build/Ragdoll.AppDir/ragdoll.desktop
chmod +x build/Ragdoll.AppDir/AppRun build/Ragdoll.AppDir/ragdoll.x86_64
