#!/bin/bash
# Deja el motor de ajedrez (Stockfish) y su licencia en Recursos/Motor, tomándolos de Homebrew.
# Si falta, primero: brew install stockfish
set -e
cd "$(dirname "$0")/.."
origen="$(brew --prefix stockfish 2>/dev/null || true)"
[ -n "$origen" ] && [ -x "$origen/bin/stockfish" ] || { echo "No encuentro Stockfish. Instálalo con: brew install stockfish"; exit 1; }
mkdir -p Recursos/Motor
cp -f "$origen/bin/stockfish" Recursos/Motor/stockfish
chmod 755 Recursos/Motor/stockfish
cp -f "$origen/Copying.txt" Recursos/Motor/LICENCIA-Stockfish.txt
cp -f "$origen/AUTHORS" Recursos/Motor/AUTORES-Stockfish.txt
chmod 644 Recursos/Motor/LICENCIA-Stockfish.txt Recursos/Motor/AUTORES-Stockfish.txt
version="$(echo uci | Recursos/Motor/stockfish | sed -n 's/^id name //p')"
echo "$version" > Recursos/Motor/VERSION.txt
echo "Motor listo: $version"
