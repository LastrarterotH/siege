#!/bin/bash
# Juega partidas entre dos niveles del motor y las repasa: sirve para ver qué dice el repaso de una partida real
# y para ajustar cuándo una jugada cuenta como genial, buena o error (Fuentes/Nucleo/Repaso.swift).
#   herramientas/repaso.sh 4 1 1014             una partida: el nivel 4 hace de persona contra Pipo, con la semilla 1014
#   herramientas/repaso.sh 4 1 1014 1 --detalle la misma, jugada por jugada
#   herramientas/repaso.sh 3 1 1 100            cien partidas: cuántas jugadas de cada tipo salen
set -euo pipefail
cd "$(dirname "$0")/.."
sdk="$(herramientas/sdk.sh)"
mkdir -p .build
swiftc -swift-version 5 -O -sdk "$sdk" -target arm64-apple-macosx14.0 \
    Fuentes/Nucleo/*.swift herramientas/repaso/main.swift -o .build/repaso
.build/repaso "$@"
