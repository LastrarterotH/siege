#!/bin/bash
# Compila Siege, la firma y la instala en /Applications.
#   ./build.sh            compila e instala
#   ./build.sh --local    compila y deja la app en .build/ sin instalar
set -e
cd "$(dirname "$0")"

sdk="$(herramientas/sdk.sh)"
objetivo="arm64-apple-macosx14.0"

# La versión y el identificador salen de Marca.swift: un solo lugar para cambiarlos.
version="$(sed -n 's/.*static let version = "\(.*\)".*/\1/p' Fuentes/Nucleo/Marca.swift)"
identificador="$(sed -n 's/.*static let bundleID = "\(.*\)".*/\1/p' Fuentes/Nucleo/Marca.swift)"
[ -n "$version" ] && [ -n "$identificador" ] || { echo "No pude leer la versión o el identificador de Marca.swift."; exit 1; }

# El motor (Stockfish) no se compila aquí: se copia el que deja herramientas/motor.sh.
[ -x Recursos/Motor/stockfish ] || { echo "Falta el motor. Corre primero: herramientas/motor.sh"; exit 1; }

app=".build/Siege.app"
rm -rf "${app:?}"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources/Motor"

echo "Compilando con $(basename "$sdk")…"
swiftc -swift-version 5 -O -parse-as-library -sdk "$sdk" -target "$objetivo" \
    Fuentes/Nucleo/*.swift Fuentes/App/*.swift \
    -o "$app/Contents/MacOS/Siege"

echo "Dibujando el ícono…"
swiftc -swift-version 5 -sdk "$sdk" -target "$objetivo" \
    Fuentes/Nucleo/Ajedrez.swift Fuentes/Nucleo/DibujoPiezas.swift Fuentes/Nucleo/DibujoMarca.swift \
    herramientas/icono/main.swift -o .build/icono
rm -rf .build/Siege.iconset
./.build/icono .build/Siege.iconset
iconutil -c icns .build/Siege.iconset -o "$app/Contents/Resources/Siege.icns"

# El motor va junto al programa; su licencia y sus autores, en los recursos.
cp Recursos/Motor/stockfish "$app/Contents/MacOS/stockfish"
cp Recursos/Motor/LICENCIA-Stockfish.txt Recursos/Motor/AUTORES-Stockfish.txt Recursos/Motor/VERSION.txt "$app/Contents/Resources/Motor/"

# Los sonidos, con los créditos del banco de instrumentos del que salieron.
if [ -d Recursos/Sonidos ]; then
    mkdir -p "$app/Contents/Resources/Sonidos"
    cp Recursos/Sonidos/*.wav Recursos/Sonidos/CREDITOS.md "$app/Contents/Resources/Sonidos/"
fi

cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>Siege</string>
    <key>CFBundleDisplayName</key><string>Siege</string>
    <key>CFBundleExecutable</key><string>Siege</string>
    <key>CFBundleIconFile</key><string>Siege</string>
    <key>CFBundleIdentifier</key><string>$identificador</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>$version</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>CFBundleDevelopmentRegion</key><string>es</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>LSApplicationCategoryType</key><string>public.app-category.board-games</string>
    <key>NSHighResolutionCapable</key><true/>
    <key>NSPrincipalClass</key><string>NSApplication</string>
</dict>
</plist>
PLIST

# Firma local. Los atributos extendidos que deja el Finder o iCloud invalidan la firma: se limpian antes,
# y la firma se verifica; si algo falla, el script se detiene y lo dice. El motor se firma primero, por ir adentro.
firmar() {
    xattr -cr "$1"
    codesign --force --options runtime --sign - "$1/Contents/MacOS/stockfish"
    codesign --force --options runtime --sign - "$1"
    codesign --verify --strict --deep "$1"
}
firmar "$app"
echo "Lista: $app"

if [ "$1" = "--local" ]; then exit 0; fi

destino="/Applications"
[ -w "$destino" ] || { echo "No puedo escribir en $destino. La app quedó en $app."; exit 1; }
pkill -x "Siege" 2>/dev/null || true
rm -rf "${destino:?}/Siege.app"
ditto "$app" "$destino/Siege.app"
# Copiar puede traer atributos de vuelta: se firma y se verifica de nuevo en su lugar.
firmar "$destino/Siege.app"
echo "Instalada en $destino/Siege.app"
