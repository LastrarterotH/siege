#!/bin/bash
# Compila y corre las pruebas de Siege. No usa Xcode ni dependencias.
# Cubren las reglas del ajedrez, la partida, la mesa (tocar, arrastrar, coronar, deshacer) y la conversación con el motor.
# Si Stockfish está en Recursos/Motor (ver herramientas/motor.sh), además comparan las reglas contra las suyas.
# La interfaz se revisa con las muestras y con el ensayo de gestos:
#   .build/Siege.app/Contents/MacOS/Siege --dibujar .build/muestras
#   .build/Siege.app/Contents/MacOS/Siege --gestos
set -euo pipefail
cd "$(dirname "$0")"

sdk="$(herramientas/sdk.sh)"
mkdir -p .build
swiftc -swift-version 5 -O -sdk "$sdk" -target arm64-apple-macosx14.0 \
    Fuentes/Nucleo/*.swift Pruebas/*.swift -o .build/pruebas
.build/pruebas
