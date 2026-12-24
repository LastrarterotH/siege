#!/bin/zsh
# Toca los nueve sonidos de Siege, de a uno y en orden, diciendo cuál es cada uno. Sirve para oírlos sin abrir la app.
# Con un nombre toca solo ese: herramientas/sonidos/oir.sh jaque
cd "$(dirname "$0")/../../Recursos/Sonidos"
typeset -A cuando
cuando=(mover "mover una pieza" mover-rival "juega el rival" captura "capturar" jaque "jaque" estrella "un reto logrado"
        victoria "ganar" derrota "perder" tablas "tablas" premio "un premio de la tienda")
todos=(mover mover-rival captura jaque estrella victoria derrota tablas premio)
[ $# -gt 0 ] && todos=("$@")
for nombre in $todos; do
    [ -f "$nombre.wav" ] || { echo "No existe $nombre.wav"; continue; }
    echo "$nombre: ${cuando[$nombre]}"
    afplay "$nombre.wav"
    sleep 1.2
done
