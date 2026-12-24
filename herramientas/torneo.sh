#!/bin/bash
# Enfrenta cada nivel del rival con el siguiente y dice quién gana y cuánto regala cada uno.
#   herramientas/torneo.sh              las siete parejas de niveles vecinos
#   herramientas/torneo.sh 2 3 40       solo el nivel 2 contra el 3, a 40 partidas
# Las parejas corren a la vez; los niveles altos tardan varios minutos.
set -euo pipefail
cd "$(dirname "$0")/.."
sdk="$(herramientas/sdk.sh)"
mkdir -p .build
swiftc -swift-version 5 -O -sdk "$sdk" -target arm64-apple-macosx14.0 \
    Fuentes/Nucleo/*.swift herramientas/torneo/main.swift -o .build/torneo
if [ $# -ge 2 ]; then
    .build/torneo "$1" "$2" "${3:-20}" "${4:-1}" --juez
    exit 0
fi
.build/torneo 1 2 40 1 --juez &
.build/torneo 2 3 40 2 --juez &
.build/torneo 3 4 40 3 --juez &
.build/torneo 4 5 30 4 --juez &
.build/torneo 5 6 20 5 --juez &
.build/torneo 6 7 14 6 --juez &
.build/torneo 7 8 6 7 --juez &
wait
