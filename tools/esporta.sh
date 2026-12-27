#!/bin/sh
# Esporta gli APK (0.13.3): sh tools/esporta.sh [release|debug] [nome]   -> build/<nome>.apk e build/<nome>-compat.apk
# La release si firma con la STESSA chiave degli APK di debug (quella dell'editor di Godot): si installa sopra e i salvataggi
# restano. Percorso e password si leggono dalle impostazioni dell'editor al momento: qui dentro non c'è nessun segreto.
set -e
cd "$(dirname "$0")/.."
TIPO=${1:-release}; NOME=${2:-furo-$TIPO}; GODOT=${GODOT:-C:/Godot/Godot.exe}
IMP=$(ls -t "$APPDATA"/Godot/editor_settings-4*.tres | head -1)
val() { sed -n "s|^export/android/$1 = \"\(.*\)\"|\1|p" "$IMP" | tr -d '\r'; }
K=$(val debug_keystore); U=$(val debug_keystore_user); P=$(val debug_keystore_pass)
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$K" GODOT_ANDROID_KEYSTORE_RELEASE_USER="${U:-androiddebugkey}" GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="${P:-android}"
mkdir -p build; sh tools/prepara.sh
# uno alla volta: due Godot insieme scriverebbero la stessa cartella .godot
for c in "Android|$NOME" "Android Compatibility|$NOME-compat"; do
  [ -n "$SOLO_MOBILE" ] && [ "${c%%|*}" != "Android" ] && continue
  "$GODOT" --headless --path . "--export-$TIPO" "${c%%|*}" "build/in-corso-${c##*|}.apk" 2>&1 | grep -iE "error|fail" | grep -v "ObjectDB" || true
  [ -s "build/in-corso-${c##*|}.apk" ] && mv -f "build/in-corso-${c##*|}.apk" "build/${c##*|}.apk"  # 0.13.6: col suo nome solo quando è finito
  rm -f "build/in-corso-${c##*|}.apk.idsig"
done
BT=$(ls -d "$LOCALAPPDATA"/Android/Sdk/build-tools/* | sort -V | tail -1)
export JAVA_HOME="$(val java_sdk_path)"
for f in "$NOME" "$NOME-compat"; do
  [ -f "build/$f.apk" ] || continue
  ls -l --time-style=long-iso "build/$f.apk" | awk '{print $8, $5 " byte", $6, $7}'
  "$BT/aapt.exe" dump badging "build/$f.apk" | grep -oE "versionCode='[^']*'|versionName='[^']*'|application-debuggable" | tr '\n' ' '
  "$JAVA_HOME/bin/java" -jar "$BT/lib/apksigner.jar" verify --print-certs "build/$f.apk" | grep "SHA-256 digest" | head -1
done
