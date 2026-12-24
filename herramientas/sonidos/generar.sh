#!/bin/zsh
# Vuelve a hacer los sonidos de Siege desde cero. Necesita FluidSynth (brew install fluid-synth) y el banco
# MuseScore_General.sf2 (se indica con SIEGE_BANCO si no está en su lugar de siempre).
set -e
cd "$(dirname "$0")/../.."
command -v fluidsynth >/dev/null || { echo "Falta FluidSynth: brew install fluid-synth"; exit 1; }
/usr/bin/python3 herramientas/sonidos/generar.py
