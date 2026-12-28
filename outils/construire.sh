#!/usr/bin/env bash
# Fabrique le dossier de l'AppImage. Usage : outils/construire.sh <numero de version>
set -euo pipefail
cd "$(dirname "$0")/.."
N="${1:-1}"
: "${GODOT:=godot}"
mkdir -p build/Ragdoll.AppDir
sed -i "s/^version\/code=.*/version\/code=$N/; s/^version\/name=.*/version\/name=\"0.$N\"/" game/export_presets.cfg
"$GODOT" --headless --path game --import
"$GODOT" --headless --path game --export-release Linux "$PWD/build/Ragdoll.AppDir/ragdoll.x86_64"
test -s build/Ragdoll.AppDir/ragdoll.pck
cp game/icon.png build/Ragdoll.AppDir/ragdoll.png
printf '#!/bin/sh\nexec "$(dirname "$(readlink -f "$0")")/ragdoll.x86_64" "$@"\n' > build/Ragdoll.AppDir/AppRun
printf '[Desktop Entry]\nType=Application\nName=Ragdoll\nExec=ragdoll.x86_64\nIcon=ragdoll\nCategories=Game;\n' > build/Ragdoll.AppDir/ragdoll.desktop
chmod +x build/Ragdoll.AppDir/AppRun build/Ragdoll.AppDir/ragdoll.x86_64
