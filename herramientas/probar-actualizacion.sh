#!/bin/zsh
# Prueba la actualización de punta a punta sin internet y sin tocar /Applications: arma una copia de Siege con un número
# de versión más alto, la comprime como se publica, y le pide a la Siege de .build/ que se reemplace por ella en una carpeta
# temporal. También prueba que rechace un zip con otra app y uno con un número que no calza.
set -euo pipefail
cd "$(dirname "$0")/.."
app=.build/Siege.app
[ -d "$app" ] || { echo "Primero: ./build.sh --local"; exit 1; }
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
mkdir -p "$t/nueva" "$t/destino"
ditto "$app" "$t/destino/Siege.app"
ditto "$app" "$t/nueva/Siege.app"
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString 99.0" "$t/nueva/Siege.app/Contents/Info.plist"
codesign --force --sign - "$t/nueva/Siege.app" 2>/dev/null
(cd "$t/nueva" && ditto -c -k --keepParent Siege.app "$t/Siege.zip")
falla=0
"$app/Contents/MacOS/Siege" --probar-actualizacion "$t/Siege.zip" 99.0 "$t/destino/Siege.app" || falla=1
quedo=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$t/destino/Siege.app/Contents/Info.plist")
[ "$quedo" = "99.0" ] && echo "ok: quedó la 99.0" || { echo "MAL: quedó la $quedo"; falla=1; }
codesign --verify --deep --strict "$t/destino/Siege.app" && echo "ok: la firma sigue intacta" || falla=1
# Un número que no calza con lo anunciado no se instala.
if "$app/Contents/MacOS/Siege" --probar-actualizacion "$t/Siege.zip" 98.0 "$t/destino/Siege.app" >/dev/null; then echo "MAL: aceptó otro número"; falla=1; else echo "ok: rechaza un número que no calza"; fi
# Un zip roto tampoco.
echo "no es un zip" > "$t/roto.zip"
if "$app/Contents/MacOS/Siege" --probar-actualizacion "$t/roto.zip" 99.0 "$t/destino/Siege.app" >/dev/null; then echo "MAL: aceptó un zip roto"; falla=1; else echo "ok: rechaza un zip roto"; fi
# Una app con la firma rota tampoco.
echo "x" >> "$t/nueva/Siege.app/Contents/Resources/Sonidos/mover.wav"
rm "$t/Siege.zip"; (cd "$t/nueva" && ditto -c -k --keepParent Siege.app "$t/Siege.zip")
if "$app/Contents/MacOS/Siege" --probar-actualizacion "$t/Siege.zip" 99.0 "$t/destino/Siege.app" >/dev/null; then echo "MAL: aceptó una firma rota"; falla=1; else echo "ok: rechaza una firma rota"; fi
[ $falla = 0 ] && echo "Todo bien." || { echo "Hubo fallas."; exit 1; }
