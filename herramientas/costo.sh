#!/bin/zsh
# Cuánto procesador gasta la app en lo que se mueve solo (el estandarte del castillo, la celebración de una jugada,
# el papel picado). No abre ninguna ventana visible ni suena. Hay que compilar antes: ./build.sh --local
cd "$(dirname "$0")/.."
SIEGE_SOLO=costo .build/Siege.app/Contents/MacOS/Siege --gestos
